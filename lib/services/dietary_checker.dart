import '../data/food_tags.dart';
import '../models/dietary.dart';
import '../models/food_item.dart';
import '../models/user_profile.dart';

enum WarningLevel {
  /// Allergy, a food on the avoid list, or against the diet (halal etc.).
  avoid,

  /// Worth knowing because of a medical condition, but not forbidden.
  caution,
}

class FoodWarning {
  const FoodWarning(this.level, this.reason);

  final WarningLevel level;

  /// Short text for alerts, e.g. "Contains peanuts (allergy)".
  final String reason;

  @override
  String toString() => reason;

  @override
  bool operator ==(Object other) =>
      other is FoodWarning && other.level == level && other.reason == reason;

  @override
  int get hashCode => Object.hash(level, reason);
}

/// Checks foods against the user's allergies, diet and medical conditions.
///
/// Food contents come from data/food_tags.dart and describe the typical
/// hawker version, so alerts are a helpful guide, not a guarantee.
class DietaryChecker {
  DietaryChecker(this.profile)
      : _allergens = {
          ...?profile?.allergens,
          ...allergensFromText(profile?.allergies ?? ''),
        },
        _avoidTerms = avoidTerms(profile?.allergies ?? '');

  /// null = no profile yet, so nothing is flagged.
  final UserProfile? profile;
  final Set<Allergen> _allergens;
  final List<String> _avoidTerms;

  static const _meatTags = {
    'pork', 'lard', 'beef', 'chicken', 'duck', 'mutton', 'meat', 'fish', 'shellfish',
  };

  /// True when the user has set anything that can produce a warning.
  bool get hasRestrictions {
    final p = profile;
    if (p == null) return false;
    return _allergens.isNotEmpty ||
        _avoidTerms.isNotEmpty ||
        p.dietaryPreference != DietaryPreference.none ||
        p.conditions.isNotEmpty;
  }

  // What the AI is told about the user: restrictions only, never who they are.

  /// Allergens and other foods to avoid, e.g. ["peanuts", "durian"].
  List<String> get avoidListForAi => {
        for (final a in _allergens) a.shortLabel,
        ..._avoidTerms,
      }.toList();

  /// "halal", "vegetarian", "vegan", or null.
  String? get dietForAi {
    final d = profile?.dietaryPreference ?? DietaryPreference.none;
    return d == DietaryPreference.none ? null : d.name;
  }

  List<String> get conditionsForAi =>
      [for (final c in profile?.conditions ?? <MedicalCondition>{}) c.label];

  /// Everything the user should know about [food], most serious first.
  List<FoodWarning> check(FoodItem food) =>
      checkNamed(food.name, carbsG: food.carbsG, fatG: food.fatG, proteinG: food.proteinG);

  /// Same as [check], for a food known only by name (e.g. from the AI).
  /// Pass the nutrients per serving when known.
  List<FoodWarning> checkNamed(
    String name, {
    double carbsG = 0,
    double fatG = 0,
    double proteinG = 0,
  }) {
    final p = profile;
    if (p == null) return const [];

    final tags = tagsForFood(name);
    final lowerName = name.toLowerCase();
    final warnings = <FoodWarning>[];
    void add(WarningLevel level, String reason) {
      final w = FoodWarning(level, reason);
      if (!warnings.contains(w)) warnings.add(w);
    }

    // 1. Allergies.
    for (final a in Allergen.values) {
      if (!_allergens.contains(a)) continue;
      if (tags.contains(a.name)) {
        add(WarningLevel.avoid, 'Contains ${a.shortLabel} (allergy)');
      } else if (tags.contains('varies')) {
        add(WarningLevel.caution, 'Varies by stall: check for ${a.shortLabel}');
      }
    }

    // 2. Other foods the user typed in.
    for (final term in _avoidTerms) {
      final termTags = tagsFromName(term);
      final nameMatch = lowerName.contains(term) ||
          (term.endsWith('s') && lowerName.contains(term.substring(0, term.length - 1)));
      if (nameMatch || termTags.any(tags.contains)) {
        add(WarningLevel.avoid, 'Contains $term (on your avoid list)');
      }
    }

    // 3. Diet.
    switch (p.dietaryPreference) {
      case DietaryPreference.none:
        break;
      case DietaryPreference.halal:
        if (tags.contains('pork') || tags.contains('lard')) {
          add(WarningLevel.avoid, 'Not halal (usually has pork or lard)');
        }
      case DietaryPreference.vegetarian:
        if (tags.any(_meatTags.contains)) {
          add(WarningLevel.avoid, 'Not vegetarian (has meat or seafood)');
        }
      case DietaryPreference.vegan:
        if (tags.any(_meatTags.contains)) {
          add(WarningLevel.avoid, 'Not vegan (has meat or seafood)');
        } else if (tags.contains('egg') || tags.contains('dairy')) {
          add(WarningLevel.avoid, 'Not vegan (has egg or dairy)');
        }
    }

    // 4. Medical conditions (per serving).
    final highSalt = tags.contains('highSodium');
    for (final c in p.conditions) {
      switch (c) {
        case MedicalCondition.diabetes:
          if (tags.contains('highSugar')) {
            add(WarningLevel.caution, 'High in sugar');
          } else if (carbsG >= 75) {
            add(WarningLevel.caution, 'High in carbs (${carbsG.round()} g)');
          }
        case MedicalCondition.highBloodPressure:
          if (highSalt) add(WarningLevel.caution, 'Usually high in salt');
        case MedicalCondition.highCholesterol:
          if (fatG >= 25) {
            add(WarningLevel.caution, 'High in fat (${fatG.round()} g)');
          } else if (tags.contains('lard')) {
            add(WarningLevel.caution, 'Cooked with lard');
          }
        case MedicalCondition.kidneyDisease:
          if (highSalt) add(WarningLevel.caution, 'Usually high in salt');
          if (proteinG >= 35) {
            add(WarningLevel.caution, 'High in protein (${proteinG.round()} g)');
          }
      }
    }

    warnings.sort((a, b) => a.level.index.compareTo(b.level.index));
    return warnings;
  }

  /// True when the food has an allergy, avoid-list or diet conflict.
  bool shouldAvoid(FoodItem food) =>
      check(food).any((w) => w.level == WarningLevel.avoid);

  /// Allergens mentioned in free text, e.g. "prawns, peanut" ->
  /// {shellfish, peanut}.
  static Set<Allergen> allergensFromText(String text) {
    final found = <Allergen>{};
    for (final term in avoidTerms(text)) {
      final tags = tagsFromName(term);
      for (final a in Allergen.values) {
        if (tags.contains(a.name)) found.add(a);
      }
    }
    return found;
  }

  /// "Peanuts, durian and coriander" -> ["peanuts", "durian", "coriander"].
  static List<String> avoidTerms(String text) => text
      .toLowerCase()
      .split(RegExp(r'[,;/\n]|\band\b|&'))
      .map((t) => t.trim())
      .where((t) => t.length >= 2 && t != 'none' && t != 'nil' && t != 'na')
      .toList();
}
