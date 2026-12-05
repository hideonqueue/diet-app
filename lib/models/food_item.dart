/// A food from the Singapore food database (Feature 4).
/// Calories are stored per ONE serving (e.g. "1 plate").
class FoodItem {
  final int? id;
  final String name;
  final String category;
  final String serving; // e.g. "1 plate", "1 bowl", "1 cup"
  final double caloriesPerServing;

  const FoodItem({
    this.id,
    required this.name,
    required this.category,
    required this.serving,
    required this.caloriesPerServing,
  });

  factory FoodItem.fromMap(Map<String, Object?> m) => FoodItem(
        id: m['id'] as int,
        name: m['name'] as String,
        category: m['category'] as String,
        serving: m['serving'] as String,
        caloriesPerServing: (m['calories'] as num).toDouble(),
      );
}
