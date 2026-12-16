import '../services/calorie_calculator.dart';
import 'food_item.dart';

/// One side of a comparison: a food, how many servings of it, and the
/// nutrients in that many servings.
class ComparedFood {
  final FoodItem food;
  final double servings;
  final Nutrients nutrients;

  const ComparedFood({
    required this.food,
    required this.servings,
    required this.nutrients,
  });
}

/// The result of comparing two foods (US24).
class FoodComparison {
  final ComparedFood first;
  final ComparedFood second;

  const FoodComparison({required this.first, required this.second});
}
