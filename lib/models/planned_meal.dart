
import 'food_item.dart';
import 'meal_log.dart';

class PlannedMeal {
  final int? id;
  final int foodId;
  final String foodName;
  final double servings;
  final double calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final MealType mealType;
  final DateTime plannedDate;

  const PlannedMeal({
    this.id,
    required this.foodId,
    required this.foodName,
    required this.servings,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.mealType,
    required this.plannedDate,
  });

  // Store dates as YYYY-MM-DD.
  static String dateKey(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  // Create a planned meal from an existing food.
  factory PlannedMeal.fromFood({
    required FoodItem food,
    required double servings,
    required MealType mealType,
    required DateTime plannedDate,
  }) {
    if (food.id == null) {
      throw ArgumentError('Food must have an ID.');
    }

    if (!servings.isFinite || servings <= 0) {
      throw ArgumentError('Servings must be positive.');
    }

    return PlannedMeal(
      foodId: food.id!,
      foodName: food.name,
      servings: servings,
      calories: food.caloriesPerServing * servings,
      proteinG: food.proteinG * servings,
      carbsG: food.carbsG * servings,
      fatG: food.fatG * servings,
      mealType: mealType,
      plannedDate: plannedDate,
    );
  }

  // Convert the model into SQLite values.
  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'food_id': foodId,
        'food_name': foodName,
        'servings': servings,
        'calories': calories,
        'protein': proteinG,
        'carbs': carbsG,
        'fat': fatG,
        'meal_type': mealType.name,
        'planned_date': dateKey(plannedDate),
      };

  // Convert a SQLite row back into a model.
  factory PlannedMeal.fromMap(Map<String, Object?> map) {
    return PlannedMeal(
      id: map['id'] as int,
      foodId: map['food_id'] as int,
      foodName: map['food_name'] as String,
      servings: (map['servings'] as num).toDouble(),
      calories: (map['calories'] as num).toDouble(),
      proteinG: (map['protein'] as num).toDouble(),
      carbsG: (map['carbs'] as num).toDouble(),
      fatG: (map['fat'] as num).toDouble(),
      mealType:
          MealType.values.byName(map['meal_type'] as String),
      plannedDate:
          DateTime.parse(map['planned_date'] as String),
    );
  }
}
