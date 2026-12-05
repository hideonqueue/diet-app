import 'package:flutter_test/flutter_test.dart';

import 'package:diet_app/models/user_profile.dart';
import 'package:diet_app/services/goal_calculator.dart';

UserProfile _profile({
  int age = 25,
  Sex sex = Sex.male,
  double heightCm = 175,
  double weightKg = 70,
  ActivityLevel activity = ActivityLevel.moderate,
  GoalType goal = GoalType.maintain,
}) =>
    UserProfile(
      age: age,
      sex: sex,
      heightCm: heightCm,
      weightKg: weightKg,
      activity: activity,
      goal: goal,
    );

void main() {
  group('BMR, maintenance and BMI', () {
    // Male, 25, 175 cm, 70 kg: 10*70 + 6.25*175 - 5*25 + 5 = 1673.75
    test('Mifflin-St Jeor for a man', () {
      expect(GoalCalculator.bmr(_profile()), closeTo(1673.75, 0.001));
    });

    // Female, 30, 160 cm, 50 kg: 500 + 1000 - 150 - 161 = 1189
    test('Mifflin-St Jeor for a woman', () {
      final p = _profile(age: 30, sex: Sex.female, heightCm: 160, weightKg: 50);
      expect(GoalCalculator.bmr(p), closeTo(1189, 0.001));
    });

    test('maintenance = BMR x activity factor', () {
      final plan = GoalCalculator.calculate(_profile(activity: ActivityLevel.sedentary));
      expect(plan.tdee, closeTo(2008.5, 0.001)); // 1673.75 x 1.2
    });

    test('BMI', () {
      expect(GoalCalculator.bmi(weightKg: 70, heightCm: 175), closeTo(22.857, 0.001));
    });
  });

  group('calorie goal', () {
    test('maintain rounds maintenance to the nearest 50', () {
      final plan = GoalCalculator.calculate(_profile()); // 2594.3 -> 2600
      expect(plan.calorieGoal, 2600);
      expect(plan.notes, isEmpty);
    });

    test('lose takes 500 off', () {
      final plan = GoalCalculator.calculate(_profile(goal: GoalType.lose));
      expect(plan.calorieGoal, 2100);
    });

    test('gain adds 300', () {
      final plan = GoalCalculator.calculate(_profile(goal: GoalType.gain));
      expect(plan.calorieGoal, 2900);
    });
  });

  group('safety rules', () {
    test('goal is never below the minimum, and the user is told', () {
      // Woman, 160 cm, 50 kg, sedentary, losing: would be about 927 kcal.
      final plan = GoalCalculator.calculate(_profile(
        age: 30,
        sex: Sex.female,
        heightCm: 160,
        weightKg: 50,
        activity: ActivityLevel.sedentary,
        goal: GoalType.lose,
      ));
      expect(plan.calorieGoal, GoalCalculator.minCaloriesFemale);
      expect(plan.notes, isNotEmpty);
    });

    test('the minimum for men is higher', () {
      expect(GoalCalculator.minimumCalories(Sex.male), 1500);
      expect(GoalCalculator.minimumCalories(Sex.female), 1200);
    });

    test('an underweight BMI cannot be given a weight-loss goal', () {
      // 180 cm, 55 kg: BMI about 17.
      final plan = GoalCalculator.calculate(_profile(
        heightCm: 180,
        weightKg: 55,
        activity: ActivityLevel.sedentary,
        goal: GoalType.lose,
      ));
      expect(plan.effectiveGoal, GoalType.maintain);
      expect(plan.calorieGoal, 1850); // maintenance 1866 -> 1850
      expect(plan.notes, isNotEmpty);
    });

    test('a normal BMI keeps the chosen goal', () {
      final plan = GoalCalculator.calculate(_profile(goal: GoalType.lose));
      expect(plan.effectiveGoal, GoalType.lose);
    });
  });

  group('protein target', () {
    test('0.8 g per kg for a sedentary adult maintaining weight', () {
      final plan = GoalCalculator.calculate(_profile(activity: ActivityLevel.sedentary));
      expect(plan.proteinTargetG, 55); // 56 -> nearest 5
    });

    test('1.2 g per kg for an active adult maintaining weight', () {
      final plan = GoalCalculator.calculate(_profile());
      expect(plan.proteinTargetG, 85); // 84 -> nearest 5
    });

    test('0.4 g per kg more when losing or gaining', () {
      final lose = GoalCalculator.calculate(_profile(goal: GoalType.lose));
      expect(lose.proteinTargetG, 110); // 1.6 x 70 = 112
    });
  });

  group('protein status', () {
    test('below, within and above the target', () {
      expect(GoalCalculator.proteinStatus(consumedG: 80, targetG: 100), ProteinStatus.below);
      expect(GoalCalculator.proteinStatus(consumedG: 100, targetG: 100), ProteinStatus.within);
      expect(GoalCalculator.proteinStatus(consumedG: 130, targetG: 100), ProteinStatus.above);
    });

    test('no divide by zero when the target is 0', () {
      expect(GoalCalculator.proteinStatus(consumedG: 50, targetG: 0), ProteinStatus.within);
    });
  });

  group('targets', () {
    test('standard fallback is 2000 kcal with no protein target', () {
      expect(DailyTargets.standard.calorieGoal, 2000);
      expect(DailyTargets.standard.proteinTargetG, isNull);
      expect(DailyTargets.standard.isPersonalised, isFalse);
    });

    test('a plan produces personalised targets', () {
      final t = GoalCalculator.calculate(_profile()).targets;
      expect(t.isPersonalised, isTrue);
      expect(t.calorieGoal, 2600);
      expect(t.proteinTargetG, 85);
    });
  });

  group('ProfileValidator', () {
    test('age must be a whole number from 18 to 100', () {
      expect(ProfileValidator.age('abc'), isNotNull);
      expect(ProfileValidator.age(''), isNotNull);
      expect(ProfileValidator.age('17'), isNotNull);
      expect(ProfileValidator.age('101'), isNotNull);
      expect(ProfileValidator.age('18'), isNull);
      expect(ProfileValidator.age(' 25 '), isNull);
    });

    test('height must be 120 to 230 cm', () {
      expect(ProfileValidator.heightCm('119'), isNotNull);
      expect(ProfileValidator.heightCm('231'), isNotNull);
      expect(ProfileValidator.heightCm('170.5'), isNull);
    });

    test('weight must be 30 to 300 kg', () {
      expect(ProfileValidator.weightKg('29'), isNotNull);
      expect(ProfileValidator.weightKg('301'), isNotNull);
      expect(ProfileValidator.weightKg('70.5'), isNull);
    });
  });

  group('UserProfile', () {
    test('survives a round trip through the database map', () {
      const original = UserProfile(
        age: 30,
        sex: Sex.female,
        heightCm: 162.5,
        weightKg: 58,
        activity: ActivityLevel.active,
        goal: GoalType.gain,
        dietaryPreference: DietaryPreference.halal,
        allergies: 'peanuts',
      );
      final copy = UserProfile.fromMap(original.toMap());
      expect(copy.age, 30);
      expect(copy.sex, Sex.female);
      expect(copy.heightCm, 162.5);
      expect(copy.weightKg, 58);
      expect(copy.activity, ActivityLevel.active);
      expect(copy.goal, GoalType.gain);
      expect(copy.dietaryPreference, DietaryPreference.halal);
      expect(copy.allergies, 'peanuts');
    });
  });
}
