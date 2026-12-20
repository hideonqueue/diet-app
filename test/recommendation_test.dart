import 'package:diet_app/data/seed_foods.dart';
import 'package:diet_app/models/dietary.dart';
import 'package:diet_app/models/food_item.dart';
import 'package:diet_app/models/meal_log.dart';
import 'package:diet_app/models/user_profile.dart';
import 'package:diet_app/models/user_settings.dart';
import 'package:diet_app/services/dietary_checker.dart';
import 'package:diet_app/services/recommendation_service.dart';
import 'package:flutter_test/flutter_test.dart';

final foods = [
  for (var i = 0; i < seedFoods.length; i++)
    FoodItem(
      id: i + 1,
      name: seedFoods[i]['name'] as String,
      category: seedFoods[i]['category'] as String,
      serving: seedFoods[i]['serving'] as String,
      caloriesPerServing: seedFoods[i]['calories'] as double,
      proteinG: seedFoods[i]['protein'] as double,
      carbsG: seedFoods[i]['carbs'] as double,
      fatG: seedFoods[i]['fat'] as double,
    ),
];

UserProfile profile({Set<Allergen> allergens = const {}, Set<MedicalCondition> conditions = const {}}) =>
    UserProfile(
      age: 30, sex: Sex.male, heightCm: 175, weightKg: 70,
      activity: ActivityLevel.moderate, goal: GoalType.maintain,
      allergens: allergens, conditions: conditions);

List<Recommendation> rec({
  UserProfile? p,
  UserSettings settings = const UserSettings(),
  double remaining = 1400,
  MealType meal = MealType.lunch,
}) =>
    RecommendationService.recommend(
      foods: foods,
      checker: DietaryChecker(p),
      settings: settings,
      remainingCalories: remaining,
      meal: meal,
    );

void main() {
  test('gives 5 main dishes for lunch', () {
    final r = rec();
    expect(r, hasLength(5));
    for (final x in r) {
      expect(['Drinks', 'Desserts', 'Fruit', 'Snacks'], isNot(contains(x.food.category)));
    }
  });

  test('never recommends a food the user is allergic to', () {
    final r = rec(p: profile(allergens: {Allergen.shellfish, Allergen.gluten, Allergen.soy}), remaining: 2000);
    final checker = DietaryChecker(profile(allergens: {Allergen.shellfish, Allergen.gluten, Allergen.soy}));
    expect(r, isNotEmpty);
    expect(r.any((x) => checker.shouldAvoid(x.food)), isFalse);
  });

  test('hidden foods and caution foods can be left out', () {
    final first = rec().first.food.name;
    expect(rec(settings: UserSettings(hiddenFoods: {first})).map((x) => x.food.name),
        isNot(contains(first)));

    final p = profile(conditions: {MedicalCondition.highBloodPressure});
    final r = rec(p: p, settings: const UserSettings(hideCautionFoods: true));
    expect(r.every((x) => x.warnings.isEmpty), isTrue);
  });

  test('focus settings change the picks', () {
    double avgProteinShare(List<Recommendation> r) =>
        r.fold<double>(0, (s, x) => s + x.food.proteinG * 4 / x.food.caloriesPerServing) / r.length;
    double avgKcal(List<Recommendation> r) =>
        r.fold<double>(0, (s, x) => s + x.food.caloriesPerServing) / r.length;
    final balanced = rec();
    final protein = rec(settings: const UserSettings(focus: RecommendationFocus.highProtein));
    final light = rec(settings: const UserSettings(focus: RecommendationFocus.lowCalorie));
    final lowSalt = rec(settings: const UserSettings(focus: RecommendationFocus.lowSalt));
    expect(avgProteinShare(protein), greaterThan(avgProteinShare(balanced)));
    expect(avgKcal(light), lessThan(avgKcal(balanced)));
    expect(lowSalt.first.food.name, isNot('Bak kut teh'));
  });

  test('favourite categories come first', () {
    final r = rec(settings: const UserSettings(preferredCategories: {'Noodles'}));
    expect(r.first.food.category, 'Noodles');
  });

  test('snacks come from snack categories and a small budget', () {
    final r = rec(meal: MealType.snack);
    expect(r.every((x) => x.food.caloriesPerServing <= 400), isTrue);
    expect(RecommendationService.mealBudget(MealType.snack, 1000), 250);
    expect(RecommendationService.mealBudget(MealType.dinner, -200), 150);
  });
}
