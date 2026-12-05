enum MealType { breakfast, lunch, dinner, snack }

extension MealTypeLabel on MealType {
  String get label => name[0].toUpperCase() + name.substring(1);
}

/// One recorded food entry (Feature 3).
///
/// [calories] is the TOTAL for this entry (calories per serving x servings),
/// saved at logging time. That way old reports don't change if the food
/// database is corrected later.
class MealLog {
  final int? id;
  final int foodId;
  final String foodName;
  final double servings;
  final double calories;
  final MealType mealType;
  final DateTime loggedAt;

  const MealLog({
    this.id,
    required this.foodId,
    required this.foodName,
    required this.servings,
    required this.calories,
    required this.mealType,
    required this.loggedAt,
  });

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'food_id': foodId,
        'food_name': foodName,
        'servings': servings,
        'calories': calories,
        'meal_type': mealType.name,
        // Local time without timezone, so text comparison in SQL sorts correctly.
        'logged_at': loggedAt.toIso8601String(),
      };

  factory MealLog.fromMap(Map<String, Object?> m) => MealLog(
        id: m['id'] as int,
        foodId: m['food_id'] as int,
        foodName: m['food_name'] as String,
        servings: (m['servings'] as num).toDouble(),
        calories: (m['calories'] as num).toDouble(),
        mealType: MealType.values.byName(m['meal_type'] as String),
        loggedAt: DateTime.parse(m['logged_at'] as String),
      );
}
