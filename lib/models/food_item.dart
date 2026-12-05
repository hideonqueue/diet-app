/// A food from the Singapore food database (Feature 4).
/// Nutrients are stored per ONE serving (e.g. "1 plate").
class FoodItem {
  final int? id;
  final String name;
  final String category;
  final String serving; // e.g. "1 plate", "1 bowl", "1 cup"
  final double caloriesPerServing;
  final double proteinG;
  final double carbsG;
  final double fatG;

  const FoodItem({
    this.id,
    required this.name,
    required this.category,
    required this.serving,
    required this.caloriesPerServing,
    this.proteinG = 0,
    this.carbsG = 0,
    this.fatG = 0,
  });

  factory FoodItem.fromMap(Map<String, Object?> m) => FoodItem(
        id: m['id'] as int,
        name: m['name'] as String,
        category: m['category'] as String,
        serving: m['serving'] as String,
        caloriesPerServing: (m['calories'] as num).toDouble(),
        proteinG: (m['protein'] as num?)?.toDouble() ?? 0,
        carbsG: (m['carbs'] as num?)?.toDouble() ?? 0,
        fatG: (m['fat'] as num?)?.toDouble() ?? 0,
      );
}
