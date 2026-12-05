import '../models/meal_log.dart';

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

  /// Sum of calories across entries.
  static double total(Iterable<MealLog> logs) =>
      logs.fold<double>(0, (sum, log) => sum + log.calories);

  /// Positive = calories left, negative = over the goal.
  static double remaining({required double goal, required double consumed}) =>
      goal - consumed;

  /// consumed / goal (1.0 = goal reached). Returns 0 if goal is not positive.
  static double progress({required double consumed, required double goal}) =>
      goal <= 0 ? 0 : consumed / goal;
}
