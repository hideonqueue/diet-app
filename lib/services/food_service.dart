import '../data/app_database.dart';
import '../models/food_comparison.dart';
import '../models/food_item.dart';
import 'calorie_calculator.dart';

/// Thrown when a selected food is no longer in the database.
class FoodNotFoundException implements Exception {
  const FoodNotFoundException();

  @override
  String toString() => 'Selected food is unavailable in the database';
}

/// US24 - the "Food Service" in the sequence diagram. Sits between the Food
/// Comparison page and the database.
class FoodService {
  FoodService(this._database);

  final AppDatabase _database;

  /// Foods whose name contains [query].
  Future<List<FoodItem>> searchFood(String query) =>
      _database.searchFoods(query);

  /// Looks up both foods again and works out their nutrients for the chosen
  /// serving sizes. Throws [FoodNotFoundException] if either is missing.
  Future<FoodComparison> compareFoods(
    int food1Id,
    int food2Id,
    double servingSize1,
    double servingSize2,
  ) async {
    final foods = await _database.getNutritionalValues(food1Id, food2Id);
    final food1 = foods[food1Id];
    final food2 = foods[food2Id];
    if (food1 == null || food2 == null) throw const FoodNotFoundException();

    return FoodComparison(
      first: _portion(food1, servingSize1),
      second: _portion(food2, servingSize2),
    );
  }

  ComparedFood _portion(FoodItem food, double servings) => ComparedFood(
        food: food,
        servings: servings,
        nutrients: CalorieCalculator.forPortionNutrients(food, servings),
      );
}
