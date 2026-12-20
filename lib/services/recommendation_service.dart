import '../data/food_tags.dart';
import '../models/food_item.dart';
import '../models/meal_log.dart';
import '../models/user_settings.dart';
import 'dietary_checker.dart';

class Recommendation {
  const Recommendation({
    required this.food,
    required this.reason,
    required this.warnings,
  });

  final FoodItem food;

  /// Why it was picked, e.g. "550 kcal, fits your 600 kcal lunch budget".
  final String reason;

  /// Health cautions (never allergies or diet conflicts: those are left out).
  final List<FoodWarning> warnings;
}

/// Picks foods for the next meal from the food list, using the user's
/// restrictions, remaining calories and recommendation settings.
class RecommendationService {
  static const _mainMealCategories = {
    'Rice', 'Noodles', 'Soup', 'Bread', 'Mains', 'Vegetables', 'Fast food', 'Egg',
  };
  static const _snackCategories = {'Snacks', 'Fruit', 'Desserts', 'Drinks', 'Egg'};

  /// The meal to recommend for at [time].
  static MealType mealFor(DateTime time) {
    final hour = time.hour;
    if (hour < 11) return MealType.breakfast;
    if (hour < 15) return MealType.lunch;
    if (hour >= 15 && hour < 17) return MealType.snack;
    if (hour < 21) return MealType.dinner;
    return MealType.snack;
  }

  /// The calories to aim for in [meal], given what is left for the day.
  static double mealBudget(MealType meal, double remainingCalories) {
    final remaining = remainingCalories < 0 ? 0.0 : remainingCalories;
    final budget = switch (meal) {
      MealType.breakfast => remaining / 3,
      MealType.lunch => remaining / 2,
      MealType.dinner => remaining,
      MealType.snack => remaining < 250 ? remaining : 250.0,
    };
    return budget.clamp(150, 900).toDouble();
  }

  static List<Recommendation> recommend({
    required List<FoodItem> foods,
    required DietaryChecker checker,
    required UserSettings settings,
    required double remainingCalories,
    required MealType meal,
    Set<String> recentFoodNames = const {},
    int count = 5,
  }) {
    final budget = mealBudget(meal, remainingCalories);
    final allowedCategories = switch (meal) {
      MealType.snack => _snackCategories,
      MealType.breakfast => {..._mainMealCategories, 'Fruit'},
      _ => _mainMealCategories,
    };

    final scored = <(double, Recommendation)>[];
    for (final food in foods) {
      if (food.id == null || food.caloriesPerServing <= 0) continue;
      if (settings.hiddenFoods.contains(food.name)) continue;
      final preferred = settings.preferredCategories.contains(food.category);
      if (!preferred && !allowedCategories.contains(food.category)) continue;

      final warnings = checker.check(food);
      if (warnings.any((w) => w.level == WarningLevel.avoid)) continue;
      if (settings.hideCautionFoods && warnings.isNotEmpty) continue;

      final score = _score(food, budget, settings, preferred,
          warnings.length, recentFoodNames.contains(food.name));
      scored.add((
        score,
        Recommendation(
          food: food,
          reason: _reason(food, budget, meal, settings.focus),
          warnings: warnings,
        ),
      ));
    }

    scored.sort((a, b) {
      final byScore = b.$1.compareTo(a.$1);
      return byScore != 0 ? byScore : a.$2.food.name.compareTo(b.$2.food.name);
    });
    return [for (final s in scored.take(count)) s.$2];
  }

  static double _score(FoodItem food, double budget, UserSettings settings,
      bool preferred, int cautions, bool eatenRecently) {
    final kcal = food.caloriesPerServing;
    final tags = tagsForFood(food.name);
    final proteinShare = (food.proteinG * 4 / kcal).clamp(0, 1).toDouble();

    // "Lower calorie" aims under the budget rather than at it.
    final target = settings.focus == RecommendationFocus.lowCalorie
        ? budget * 0.65
        : budget;

    // How close the food is to the target: 2 = exact, lower = further.
    double score = 2 * (1 - ((kcal - target).abs() / target)).clamp(-1, 1).toDouble();

    switch (settings.focus) {
      case RecommendationFocus.balanced:
        score += proteinShare * 2;
        if (tags.contains('highSugar')) score -= 0.3;
      case RecommendationFocus.highProtein:
        score += proteinShare * 6;
      case RecommendationFocus.lowCalorie:
        score += (1 - kcal / budget).clamp(-1, 1).toDouble();
      case RecommendationFocus.lowSugar:
        if (tags.contains('highSugar')) score -= 2;
        score -= food.carbsG / 60;
      case RecommendationFocus.lowSalt:
        if (tags.contains('highSodium')) score -= 2;
    }

    if (preferred) score += 1;
    score -= 0.7 * cautions;
    if (eatenRecently) score -= 0.4; // a little variety
    return score;
  }

  static String _reason(
      FoodItem food, double budget, MealType meal, RecommendationFocus focus) {
    final kcal = food.caloriesPerServing.round();
    final base = kcal <= budget * 1.15
        ? '$kcal kcal, fits your ${budget.round()} kcal ${meal.label.toLowerCase()} budget'
        : '$kcal kcal, a bit over your ${budget.round()} kcal ${meal.label.toLowerCase()} budget';
    return switch (focus) {
      RecommendationFocus.highProtein ||
      RecommendationFocus.balanced =>
        '$base · ${food.proteinG.round()} g protein',
      RecommendationFocus.lowSugar => '$base · ${food.carbsG.round()} g carbs',
      _ => base,
    };
  }
}
