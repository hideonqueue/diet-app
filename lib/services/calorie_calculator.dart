import '../models/food_item.dart';
import '../models/meal_log.dart';

/// Formats grams for display: 6.0 -> "6.0 g", 37.5 -> "38 g".
String formatGrams(double grams) =>
    '${grams >= 10 ? grams.round().toString() : grams.toStringAsFixed(1)} g';

/// Calories and macronutrients together.
class Nutrients {
  final double calories;
  final double proteinG;
  final double carbsG;
  final double fatG;

  const Nutrients({
    this.calories = 0,
    this.proteinG = 0,
    this.carbsG = 0,
    this.fatG = 0,
  });

  static const Nutrients zero = Nutrients();

  Nutrients operator +(Nutrients other) => Nutrients(
        calories: calories + other.calories,
        proteinG: proteinG + other.proteinG,
        carbsG: carbsG + other.carbsG,
        fatG: fatG + other.fatG,
      );

  Nutrients scaled(double factor) => Nutrients(
        calories: calories * factor,
        proteinG: proteinG * factor,
        carbsG: carbsG * factor,
        fatG: fatG * factor,
      );

  /// Energy from macros: protein 4 kcal/g, carbs 4 kcal/g, fat 9 kcal/g.
  double get macroKcal => proteinG * 4 + carbsG * 4 + fatG * 9;

  /// Share of macro energy (0 to 1). All 0 if nothing was recorded.
  double get proteinShare => macroKcal == 0 ? 0 : proteinG * 4 / macroKcal;
  double get carbsShare => macroKcal == 0 ? 0 : carbsG * 4 / macroKcal;
  double get fatShare => macroKcal == 0 ? 0 : fatG * 9 / macroKcal;
}

/// Calorie Intake Calculation. Pure functions with no database or UI,
/// so they are easy to unit test (see test/calorie_calculator_test.dart).
class CalorieCalculator {
  /// Temporary default. Feature 6 (Diet Goal Setting) should replace this
  /// with the user's own goal calculated from their profile.
  static const double defaultDailyGoal = 2000;

  /// Calories for one food entry: calories per serving x number of servings.
  static double forPortion({
    required double caloriesPerServing,
    required double servings,
  }) {
    if (caloriesPerServing < 0) {
      throw ArgumentError.value(caloriesPerServing, 'caloriesPerServing', 'must not be negative');
    }
    if (servings <= 0) {
      throw ArgumentError.value(servings, 'servings', 'must be greater than 0');
    }
    return caloriesPerServing * servings;
  }

  /// Calories + protein + carbs + fat for [servings] of [food].
  static Nutrients forPortionNutrients(FoodItem food, double servings) {
    // forPortion checks the input and throws if it is invalid.
    final calories = forPortion(
      caloriesPerServing: food.caloriesPerServing,
      servings: servings,
    );
    return Nutrients(
      calories: calories,
      proteinG: food.proteinG * servings,
      carbsG: food.carbsG * servings,
      fatG: food.fatG * servings,
    );
  }

  /// Sum of calories across entries.
  static double total(Iterable<MealLog> logs) =>
      logs.fold<double>(0, (sum, log) => sum + log.calories);

  /// Sum of calories and macros across entries.
  static Nutrients totalNutrients(Iterable<MealLog> logs) =>
      logs.fold<Nutrients>(
        Nutrients.zero,
        (sum, log) => sum +
            Nutrients(
              calories: log.calories,
              proteinG: log.proteinG,
              carbsG: log.carbsG,
              fatG: log.fatG,
            ),
      );

  /// Positive = calories left, negative = over the goal.
  static double remaining({required double goal, required double consumed}) =>
      goal - consumed;

  /// consumed / goal (1.0 = goal reached). Returns 0 if goal is not positive.
  static double progress({required double consumed, required double goal}) =>
      goal <= 0 ? 0 : consumed / goal;
}
