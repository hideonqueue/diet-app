import 'package:diet_app/data/food_tags.dart';
import 'package:diet_app/data/seed_foods.dart';
import 'package:diet_app/models/dietary.dart';
import 'package:diet_app/models/food_item.dart';
import 'package:diet_app/models/user_profile.dart';
import 'package:diet_app/services/dietary_checker.dart';
import 'package:flutter_test/flutter_test.dart';

UserProfile profile({
  DietaryPreference diet = DietaryPreference.none,
  Set<Allergen> allergens = const {},
  Set<MedicalCondition> conditions = const {},
  String other = '',
}) =>
    UserProfile(
      age: 30,
      sex: Sex.female,
      heightCm: 160,
      weightKg: 55,
      activity: ActivityLevel.light,
      goal: GoalType.maintain,
      dietaryPreference: diet,
      allergens: allergens,
      conditions: conditions,
      allergies: other,
    );

FoodItem food(String name) {
  final m = seedFoods.firstWhere((f) => f['name'] == name);
  return FoodItem(
    id: 1,
    name: name,
    category: m['category'] as String,
    serving: m['serving'] as String,
    caloriesPerServing: m['calories'] as double,
    proteinG: m['protein'] as double,
    carbsG: m['carbs'] as double,
    fatG: m['fat'] as double,
  );
}

void main() {
  test('every starter food has hand-checked tags', () {
    final missing = [
      for (final f in seedFoods)
        if (!foodTags.containsKey(f['name'])) f['name'],
    ];
    expect(missing, isEmpty);
    expect(foodTags.keys.toSet().difference({for (final f in seedFoods) f['name']}), isEmpty,
        reason: 'tags for a food that no longer exists');
  });

  test('no profile means no warnings', () {
    expect(DietaryChecker(null).check(food('Laksa')), isEmpty);
  });

  test('peanut allergy flags satay and nasi lemak but not chicken rice', () {
    final c = DietaryChecker(profile(allergens: {Allergen.peanut}));
    expect(c.shouldAvoid(food('Chicken satay (with sauce)')), isTrue);
    expect(c.shouldAvoid(food('Nasi lemak')), isTrue);
    expect(c.shouldAvoid(food('Chicken rice')), isFalse);
    expect(c.check(food('Nasi lemak')).first.reason, 'Contains peanuts (allergy)');
  });

  test('allergies typed as text count too', () {
    final c = DietaryChecker(profile(other: 'Prawns, durian'));
    expect(c.shouldAvoid(food('Laksa')), isTrue); // shellfish
    expect(c.shouldAvoid(food('Apple')), isFalse);
    expect(DietaryChecker.allergensFromText('prawns and peanut'),
        {Allergen.shellfish, Allergen.peanut});
  });

  test('other foods to avoid match by name', () {
    final c = DietaryChecker(profile(other: 'bananas'));
    expect(c.check(food('Banana')).single.reason, 'Contains bananas (on your avoid list)');
  });

  test('halal flags pork and lard dishes only', () {
    final c = DietaryChecker(profile(diet: DietaryPreference.halal));
    expect(c.shouldAvoid(food('Char siew rice')), isTrue);
    expect(c.shouldAvoid(food('Char kway teow')), isTrue); // lard
    expect(c.shouldAvoid(food('Chicken rice')), isFalse);
  });

  test('vegetarian and vegan', () {
    final veg = DietaryChecker(profile(diet: DietaryPreference.vegetarian));
    expect(veg.shouldAvoid(food('Fishball noodles (soup)')), isTrue);
    expect(veg.shouldAvoid(food('Kaya toast')), isFalse);
    final vegan = DietaryChecker(profile(diet: DietaryPreference.vegan));
    expect(vegan.shouldAvoid(food('Kaya toast')), isTrue); // egg, butter
    expect(vegan.shouldAvoid(food('Tofu (firm)')), isFalse);
  });

  test('medical conditions give cautions, not avoid', () {
    final c = DietaryChecker(profile(conditions: {
      MedicalCondition.diabetes,
      MedicalCondition.highBloodPressure,
    }));
    final w = c.check(food('Milo dinosaur'));
    expect(w.map((x) => x.reason), contains('High in sugar'));
    expect(w.every((x) => x.level == WarningLevel.caution), isTrue);
    expect(c.check(food('Bak kut teh')).map((x) => x.reason), contains('Usually high in salt'));
    expect(c.shouldAvoid(food('Milo dinosaur')), isFalse);
  });

  test('allergy warnings come before cautions', () {
    final c = DietaryChecker(profile(
        allergens: {Allergen.shellfish}, conditions: {MedicalCondition.highBloodPressure}));
    final w = c.check(food('Laksa'));
    expect(w.first.level, WarningLevel.avoid);
    expect(w.last.level, WarningLevel.caution);
  });

  test('foods not in the list are judged by their name', () {
    final c = DietaryChecker(profile(allergens: {Allergen.shellfish}));
    expect(c.checkNamed('Chilli crab').first.level, WarningLevel.avoid);
    expect(tagsFromName('Eggplant with minced pork'), {'pork'});
  });

  test('what the AI is told is only restrictions', () {
    final c = DietaryChecker(profile(
        diet: DietaryPreference.halal,
        allergens: {Allergen.egg},
        conditions: {MedicalCondition.diabetes},
        other: 'durian'));
    expect(c.avoidListForAi, containsAll(['egg', 'durian']));
    expect(c.dietForAi, 'halal');
    expect(c.conditionsForAi, ['Diabetes / pre-diabetes']);
  });

  test('allergens and conditions survive saving to the database format', () {
    final p = profile(allergens: {Allergen.soy, Allergen.sesame}, conditions: {MedicalCondition.kidneyDisease});
    final back = UserProfile.fromMap({...p.toMap()});
    expect(back.allergens, {Allergen.soy, Allergen.sesame});
    expect(back.conditions, {MedicalCondition.kidneyDisease});
    expect(decodeEnumSet('soy,unknown,,egg', Allergen.values), {Allergen.soy, Allergen.egg});
  });
}
