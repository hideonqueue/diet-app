// Answers from the AI backend (backend/main.py), read defensively: a missing
// or odd value becomes a safe default instead of crashing a screen.

import 'food_item.dart';
import 'meal_log.dart';

double _num(Object? v) {
  final n = v is num ? v.toDouble() : double.tryParse('${v ?? ''}');
  return n == null || !n.isFinite || n < 0 ? 0 : n;
}

String? _text(Object? v) {
  final s = v?.toString().trim() ?? '';
  return s.isEmpty ? null : s;
}

/// Nutrition for one serving, estimated by the AI.
class AiEstimate {
  const AiEstimate({
    required this.serving,
    required this.calories,
    this.proteinG = 0,
    this.carbsG = 0,
    this.fatG = 0,
    this.sugarG = 0,
    this.sodiumMg = 0,
  });

  final String serving;
  final double calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final double sugarG;
  final double sodiumMg;

  static AiEstimate? fromJson(Object? json) {
    if (json is! Map) return null;
    final calories = _num(json['calories']);
    if (calories <= 0) return null;
    return AiEstimate(
      serving: _text(json['serving']) ?? '1 serving',
      calories: calories,
      proteinG: _num(json['protein_g']),
      carbsG: _num(json['carbs_g']),
      fatG: _num(json['fat_g']),
      sugarG: _num(json['sugar_g']),
      sodiumMg: _num(json['sodium_mg']),
    );
  }

  /// A food the app can save and log (category "AI estimate").
  FoodItem toFood(String name) => FoodItem(
        name: name,
        category: 'AI estimate',
        serving: serving,
        caloriesPerServing: calories,
        proteinG: proteinG,
        carbsG: carbsG,
        fatG: fatG,
      );
}

/// One variety of a dish, e.g. "Roasted chicken rice".
class DishVariety {
  const DishVariety({
    required this.name,
    required this.estimate,
    this.dbName,
    this.description = '',
    this.watchOut,
    this.tip = '',
  });

  final String name;

  /// The matching food in the app's list, if there is one.
  final String? dbName;
  final String description;
  final AiEstimate estimate;
  final String? watchOut;
  final String tip;

  static DishVariety? fromJson(Object? json) {
    if (json is! Map) return null;
    final name = _text(json['name']);
    final estimate = AiEstimate.fromJson(json);
    if (name == null || estimate == null) return null;
    return DishVariety(
      name: name,
      dbName: _text(json['db_name']),
      description: _text(json['description']) ?? '',
      estimate: estimate,
      watchOut: _text(json['watch_out']),
      tip: _text(json['tip']) ?? '',
    );
  }
}

class VarietyComparison {
  const VarietyComparison({
    required this.dish,
    required this.varieties,
    this.healthiest,
    this.summary = '',
  });

  final String dish;
  final List<DishVariety> varieties;
  final String? healthiest;
  final String summary;

  factory VarietyComparison.fromJson(Map<String, dynamic> json) {
    final list = json['varieties'];
    return VarietyComparison(
      dish: _text(json['dish']) ?? '',
      varieties: [
        if (list is List)
          for (final v in list) ?DishVariety.fromJson(v),
      ],
      healthiest: _text(json['healthiest']),
      summary: _text(json['summary']) ?? '',
    );
  }
}

/// One food heard in a spoken meal.
class ParsedMealItem {
  const ParsedMealItem({
    required this.name,
    required this.servings,
    this.dbName,
    this.estimate,
    this.heard = '',
  });

  final String name;
  final double servings;

  /// The matching food in the app's list, if there is one.
  final String? dbName;

  /// Set when the food is not in the app's list.
  final AiEstimate? estimate;
  final String heard;

  static ParsedMealItem? fromJson(Object? json) {
    if (json is! Map) return null;
    final dbName = _text(json['db_name']);
    final name = dbName ?? _text(json['name']);
    final estimate = AiEstimate.fromJson(json['estimate']);
    if (name == null || (dbName == null && estimate == null)) return null;
    final servings = _num(json['servings']);
    return ParsedMealItem(
      name: name,
      dbName: dbName,
      servings: servings > 0 ? servings.clamp(0.25, 20).toDouble() : 1,
      estimate: estimate,
      heard: _text(json['heard']) ?? '',
    );
  }
}

class ParsedMeal {
  const ParsedMeal({required this.items, this.mealType});

  final List<ParsedMealItem> items;
  final MealType? mealType;

  factory ParsedMeal.fromJson(Map<String, dynamic> json) {
    final list = json['items'];
    return ParsedMeal(
      items: [
        if (list is List)
          for (final i in list) ?ParsedMealItem.fromJson(i),
      ],
      mealType: MealType.values.asNameMap()[json['meal_type']],
    );
  }
}
