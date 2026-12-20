// The user's dietary profile (Feature 2). Stored on the device only.

import 'dietary.dart';

enum Sex { male, female }

enum ActivityLevel { sedentary, light, moderate, active, veryActive }

enum GoalType { lose, maintain, gain }

enum DietaryPreference { none, halal, vegetarian, vegan }

extension SexLabel on Sex {
  String get label => this == Sex.male ? 'Male' : 'Female';
}

extension ActivityLevelLabel on ActivityLevel {
  String get label {
    switch (this) {
      case ActivityLevel.sedentary:
        return 'Sedentary';
      case ActivityLevel.light:
        return 'Lightly active';
      case ActivityLevel.moderate:
        return 'Moderately active';
      case ActivityLevel.active:
        return 'Very active';
      case ActivityLevel.veryActive:
        return 'Extra active';
    }
  }

  String get description {
    switch (this) {
      case ActivityLevel.sedentary:
        return 'Little or no exercise, mostly sitting';
      case ActivityLevel.light:
        return 'Light exercise 1 to 3 days a week';
      case ActivityLevel.moderate:
        return 'Moderate exercise 3 to 5 days a week';
      case ActivityLevel.active:
        return 'Hard exercise 6 to 7 days a week';
      case ActivityLevel.veryActive:
        return 'Very hard exercise daily, or a physical job';
    }
  }
}

extension GoalTypeLabel on GoalType {
  String get label {
    switch (this) {
      case GoalType.lose:
        return 'Lose weight';
      case GoalType.maintain:
        return 'Maintain weight';
      case GoalType.gain:
        return 'Gain weight';
    }
  }
}

extension DietaryPreferenceLabel on DietaryPreference {
  String get label {
    switch (this) {
      case DietaryPreference.none:
        return 'No preference';
      case DietaryPreference.halal:
        return 'Halal';
      case DietaryPreference.vegetarian:
        return 'Vegetarian';
      case DietaryPreference.vegan:
        return 'Vegan';
    }
  }
}

class UserProfile {
  final int age;
  final Sex sex; // used by the calorie formula
  final double heightCm;
  final double weightKg;
  final ActivityLevel activity;
  final GoalType goal;
  final DietaryPreference dietaryPreference;

  /// Other foods or ingredients to avoid, as free text (e.g. "durian, coriander").
  /// Matched against food names, and words like "prawns" also count as an
  /// allergen (see DietaryChecker).
  final String allergies;

  /// Allergies picked from the common list.
  final Set<Allergen> allergens;

  final Set<MedicalCondition> conditions;

  const UserProfile({
    required this.age,
    required this.sex,
    required this.heightCm,
    required this.weightKg,
    required this.activity,
    required this.goal,
    this.dietaryPreference = DietaryPreference.none,
    this.allergies = '',
    this.allergens = const {},
    this.conditions = const {},
  });

  /// user_id is added by AppDatabase (it knows who is logged in).
  Map<String, Object?> toMap() => {
    'age': age,
    'sex': sex.name,
    'height_cm': heightCm,
    'weight_kg': weightKg,
    'activity': activity.name,
    'goal': goal.name,
    'dietary_preference': dietaryPreference.name,
    'allergies': allergies,
    'allergens': encodeEnumSet(allergens),
    'medical_conditions': encodeEnumSet(conditions),
  };

  factory UserProfile.fromMap(Map<String, Object?> m) => UserProfile(
    age: m['age'] as int,
    sex: Sex.values.byName(m['sex'] as String),
    heightCm: (m['height_cm'] as num).toDouble(),
    weightKg: (m['weight_kg'] as num).toDouble(),
    activity: ActivityLevel.values.byName(m['activity'] as String),
    goal: GoalType.values.byName(m['goal'] as String),
    dietaryPreference: DietaryPreference.values.byName(
      m['dietary_preference'] as String,
    ),
    allergies: (m['allergies'] as String?) ?? '',
    allergens: decodeEnumSet(m['allergens'], Allergen.values),
    conditions: decodeEnumSet(m['medical_conditions'], MedicalCondition.values),
  );
}
