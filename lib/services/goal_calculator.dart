import '../models/user_profile.dart';
import 'calorie_calculator.dart';

/// The targets the reports compare against.
class DailyTargets {
  final double calorieGoal;

  /// null until the user has filled in their profile.
  final double? proteinTargetG;

  /// false = the standard 2000 kcal fallback, true = worked out from the profile.
  final bool isPersonalised;

  const DailyTargets({
    required this.calorieGoal,
    this.proteinTargetG,
    required this.isPersonalised,
  });

  /// Used until a profile exists.
  static const DailyTargets standard = DailyTargets(
    calorieGoal: CalorieCalculator.defaultDailyGoal,
    isPersonalised: false,
  );
}

enum ProteinStatus { below, within, above }

/// Everything worked out from a profile.
class GoalPlan {
  final double bmr; // resting energy use, kcal/day
  final double tdee; // BMR x activity, kcal/day (maintenance)
  final double bmi;
  final double calorieGoal; // after goal adjustment and safety rules
  final double proteinTargetG;

  /// The goal actually applied. Can differ from what the user chose
  /// (e.g. "lose" becomes "maintain" for a BMI under 18.5).
  final GoalType effectiveGoal;

  /// Plain-English messages explaining any safety adjustment.
  final List<String> notes;

  const GoalPlan({
    required this.bmr,
    required this.tdee,
    required this.bmi,
    required this.calorieGoal,
    required this.proteinTargetG,
    required this.effectiveGoal,
    required this.notes,
  });

  DailyTargets get targets => DailyTargets(
        calorieGoal: calorieGoal,
        proteinTargetG: proteinTargetG,
        isPersonalised: true,
      );
}

/// Diet Goal Setting maths (Feature 6) and protein comparison (Feature 8).
/// Pure functions with no database or UI, so they are easy to unit test.
///
/// These are general estimates, not medical advice.
class GoalCalculator {
  static const int minAge = 18;
  static const int maxAge = 100;
  static const double minHeightCm = 120;
  static const double maxHeightCm = 230;
  static const double minWeightKg = 30;
  static const double maxWeightKg = 300;

  /// Calories are never set below these (a common safety floor).
  static const double minCaloriesFemale = 1200;
  static const double minCaloriesMale = 1500;

  /// Below this BMI the app will not set a weight-loss target.
  static const double underweightBmi = 18.5;

  /// kcal per day added to or taken off maintenance.
  static const double loseAdjustment = -500; // about 0.5 kg a week
  static const double gainAdjustment = 300; // a modest, gradual surplus

  /// Protein counts as "within target" from 90% up to 120% of the target.
  static const double proteinWithinLow = 0.9;
  static const double proteinWithinHigh = 1.2;

  static double bmi({required double weightKg, required double heightCm}) {
    final m = heightCm / 100;
    return weightKg / (m * m);
  }

  /// Mifflin-St Jeor equation: calories the body uses at rest.
  static double bmr(UserProfile p) =>
      10 * p.weightKg +
      6.25 * p.heightCm -
      5 * p.age +
      (p.sex == Sex.male ? 5 : -161);

  static double activityFactor(ActivityLevel level) => switch (level) {
        ActivityLevel.sedentary => 1.2,
        ActivityLevel.light => 1.375,
        ActivityLevel.moderate => 1.55,
        ActivityLevel.active => 1.725,
        ActivityLevel.veryActive => 1.9,
      };

  static double calorieAdjustment(GoalType goal) => switch (goal) {
        GoalType.lose => loseAdjustment,
        GoalType.maintain => 0,
        GoalType.gain => gainAdjustment,
      };

  static double minimumCalories(Sex sex) =>
      sex == Sex.male ? minCaloriesMale : minCaloriesFemale;

  /// Grams of protein per kg of body weight.
  /// 0.8 is the usual baseline for adults, 1.2 for people who exercise
  /// regularly, and 0.4 more when losing or gaining weight.
  static double proteinPerKg(ActivityLevel level, GoalType goal) {
    final base =
        (level == ActivityLevel.sedentary || level == ActivityLevel.light) ? 0.8 : 1.2;
    return goal == GoalType.maintain ? base : base + 0.4;
  }

  static GoalPlan calculate(UserProfile p) {
    final notes = <String>[];
    final bmrValue = bmr(p);
    final tdee = bmrValue * activityFactor(p.activity);
    final bmiValue = bmi(weightKg: p.weightKg, heightCm: p.heightCm);

    var goal = p.goal;
    if (goal == GoalType.lose && bmiValue < underweightBmi) {
      goal = GoalType.maintain;
      notes.add(
        'Your BMI is below 18.5, so weight loss is not recommended. '
        'Your target is set to maintain your weight.',
      );
    }

    var calories = tdee + calorieAdjustment(goal);
    final floor = minimumCalories(p.sex);
    if (calories < floor) {
      calories = floor;
      notes.add(
        'Your calorie target was raised to ${floor.round()} kcal, the lowest '
        'level this app will suggest. Eating less than this is not advised '
        'without medical supervision.',
      );
    }
    // Round to the nearest 50 kcal. The floors are multiples of 50, so
    // rounding can never push the goal below the floor.
    calories = (calories / 50).round() * 50.0;

    final protein = proteinPerKg(p.activity, goal) * p.weightKg;

    return GoalPlan(
      bmr: bmrValue,
      tdee: tdee,
      bmi: bmiValue,
      calorieGoal: calories,
      proteinTargetG: (protein / 5).round() * 5.0, // nearest 5 g
      effectiveGoal: goal,
      notes: notes,
    );
  }

  /// Below / within / above the protein target (Feature 8).
  static ProteinStatus proteinStatus({
    required double consumedG,
    required double targetG,
  }) {
    if (targetG <= 0) return ProteinStatus.within;
    final ratio = consumedG / targetG;
    if (ratio < proteinWithinLow) return ProteinStatus.below;
    if (ratio > proteinWithinHigh) return ProteinStatus.above;
    return ProteinStatus.within;
  }
}

/// Form validation for the profile screen. Each returns null when valid,
/// or a message to show under the field.
class ProfileValidator {
  static String? age(String? text) {
    final v = int.tryParse((text ?? '').trim());
    if (v == null) return 'Enter your age in whole years';
    if (v < GoalCalculator.minAge) {
      return "This app's targets are designed for adults (18 and over)";
    }
    if (v > GoalCalculator.maxAge) return 'Enter an age of ${GoalCalculator.maxAge} or less';
    return null;
  }

  static String? heightCm(String? text) {
    final v = double.tryParse((text ?? '').trim());
    if (v == null) return 'Enter your height in cm';
    if (v < GoalCalculator.minHeightCm || v > GoalCalculator.maxHeightCm) {
      return 'Enter a height between ${GoalCalculator.minHeightCm.round()} and '
          '${GoalCalculator.maxHeightCm.round()} cm';
    }
    return null;
  }

  static String? weightKg(String? text) {
    final v = double.tryParse((text ?? '').trim());
    if (v == null) return 'Enter your weight in kg';
    if (v < GoalCalculator.minWeightKg || v > GoalCalculator.maxWeightKg) {
      return 'Enter a weight between ${GoalCalculator.minWeightKg.round()} and '
          '${GoalCalculator.maxWeightKg.round()} kg';
    }
    return null;
  }
}
