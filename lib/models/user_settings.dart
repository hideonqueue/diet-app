import 'dart:convert';

import 'meal_log.dart';

/// What the "Recommended for you" list should favour.
enum RecommendationFocus { balanced, highProtein, lowCalorie, lowSugar, lowSalt }

extension RecommendationFocusLabel on RecommendationFocus {
  String get label => switch (this) {
        RecommendationFocus.balanced => 'Balanced',
        RecommendationFocus.highProtein => 'High protein',
        RecommendationFocus.lowCalorie => 'Lower calorie',
        RecommendationFocus.lowSugar => 'Less sugar',
        RecommendationFocus.lowSalt => 'Less salt',
      };
}

/// One reminder: a time of day for a meal.
class MealReminder {
  const MealReminder({
    required this.meal,
    required this.hour,
    required this.minute,
    this.enabled = true,
  });

  final MealType meal;
  final int hour;
  final int minute;
  final bool enabled;

  MealReminder copyWith({int? hour, int? minute, bool? enabled}) => MealReminder(
        meal: meal,
        hour: hour ?? this.hour,
        minute: minute ?? this.minute,
        enabled: enabled ?? this.enabled,
      );

  Map<String, Object?> toJson() =>
      {'meal': meal.name, 'hour': hour, 'minute': minute, 'enabled': enabled};

  static MealReminder? fromJson(Object? json) {
    if (json is! Map) return null;
    final meal = MealType.values.asNameMap()[json['meal']];
    final hour = json['hour'];
    final minute = json['minute'];
    if (meal == null || hour is! int || minute is! int) return null;
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
    return MealReminder(
        meal: meal, hour: hour, minute: minute, enabled: json['enabled'] != false);
  }
}

/// Settings per user, stored as JSON in the user_settings table.
class UserSettings {
  const UserSettings({
    this.focus = RecommendationFocus.balanced,
    this.preferredCategories = const {},
    this.hiddenFoods = const {},
    this.showRecommendations = true,
    this.hideCautionFoods = false,
    this.hideAvoidFoods = false,
    this.remindersEnabled = false,
    this.mealReminders = defaultMealReminders,
    this.planReminderEnabled = false,
    this.planReminderHour = 21,
    this.planReminderMinute = 0,
  });

  // ---- Recommendations ----
  final RecommendationFocus focus;

  /// Food categories to show first (e.g. "Noodles"). Empty = no preference.
  final Set<String> preferredCategories;

  /// Foods the user tapped "Not for me" on, by name.
  final Set<String> hiddenFoods;

  final bool showRecommendations;

  /// Leave out foods with a health caution (e.g. high salt) from
  /// recommendations. Foods to avoid (allergies, diet) are always left out.
  final bool hideCautionFoods;

  // ---- Food lists ----

  /// Hide foods to avoid from the food search on the Log and Plan screens.
  /// When off, they are shown with a warning instead.
  final bool hideAvoidFoods;

  // ---- Reminders ----
  final bool remindersEnabled;
  final List<MealReminder> mealReminders;

  /// An evening reminder to plan tomorrow's meals.
  final bool planReminderEnabled;
  final int planReminderHour;
  final int planReminderMinute;

  static const defaultMealReminders = [
    MealReminder(meal: MealType.breakfast, hour: 8, minute: 0),
    MealReminder(meal: MealType.lunch, hour: 12, minute: 30),
    MealReminder(meal: MealType.dinner, hour: 19, minute: 0),
    MealReminder(meal: MealType.snack, hour: 16, minute: 0, enabled: false),
  ];

  UserSettings copyWith({
    RecommendationFocus? focus,
    Set<String>? preferredCategories,
    Set<String>? hiddenFoods,
    bool? showRecommendations,
    bool? hideCautionFoods,
    bool? hideAvoidFoods,
    bool? remindersEnabled,
    List<MealReminder>? mealReminders,
    bool? planReminderEnabled,
    int? planReminderHour,
    int? planReminderMinute,
  }) =>
      UserSettings(
        focus: focus ?? this.focus,
        preferredCategories: preferredCategories ?? this.preferredCategories,
        hiddenFoods: hiddenFoods ?? this.hiddenFoods,
        showRecommendations: showRecommendations ?? this.showRecommendations,
        hideCautionFoods: hideCautionFoods ?? this.hideCautionFoods,
        hideAvoidFoods: hideAvoidFoods ?? this.hideAvoidFoods,
        remindersEnabled: remindersEnabled ?? this.remindersEnabled,
        mealReminders: mealReminders ?? this.mealReminders,
        planReminderEnabled: planReminderEnabled ?? this.planReminderEnabled,
        planReminderHour: planReminderHour ?? this.planReminderHour,
        planReminderMinute: planReminderMinute ?? this.planReminderMinute,
      );

  Map<String, Object?> toJson() => {
        'focus': focus.name,
        'preferred_categories': preferredCategories.toList()..sort(),
        'hidden_foods': hiddenFoods.toList()..sort(),
        'show_recommendations': showRecommendations,
        'hide_caution_foods': hideCautionFoods,
        'hide_avoid_foods': hideAvoidFoods,
        'reminders_enabled': remindersEnabled,
        'meal_reminders': [for (final r in mealReminders) r.toJson()],
        'plan_reminder_enabled': planReminderEnabled,
        'plan_reminder_hour': planReminderHour,
        'plan_reminder_minute': planReminderMinute,
      };

  String toJsonString() => jsonEncode(toJson());

  /// Reads saved settings. Anything missing or broken falls back to the
  /// default, so an old or damaged row never stops the app.
  factory UserSettings.fromJsonString(String text) {
    Object? data;
    try {
      data = jsonDecode(text);
    } on FormatException {
      data = null;
    }
    if (data is! Map) return const UserSettings();

    Set<String> strings(Object? v) =>
        v is List ? {for (final s in v) if (s is String) s} : <String>{};
    bool flag(String key, bool fallback) =>
        data is Map && data[key] is bool ? data[key] as bool : fallback;
    int number(String key, int fallback, int max) {
      final v = data is Map ? data[key] : null;
      return v is int && v >= 0 && v <= max ? v : fallback;
    }

    const d = UserSettings();
    final reminders = [
      for (final r in (data['meal_reminders'] is List ? data['meal_reminders'] as List : const []))
        ?MealReminder.fromJson(r),
    ];
    // Keep one reminder per meal, adding defaults for any that are missing.
    final byMeal = {for (final r in reminders) r.meal: r};
    final merged = [
      for (final def in defaultMealReminders) byMeal[def.meal] ?? def,
    ];

    return UserSettings(
      focus: RecommendationFocus.values.asNameMap()[data['focus']] ?? d.focus,
      preferredCategories: strings(data['preferred_categories']),
      hiddenFoods: strings(data['hidden_foods']),
      showRecommendations: flag('show_recommendations', d.showRecommendations),
      hideCautionFoods: flag('hide_caution_foods', d.hideCautionFoods),
      hideAvoidFoods: flag('hide_avoid_foods', d.hideAvoidFoods),
      remindersEnabled: flag('reminders_enabled', d.remindersEnabled),
      mealReminders: merged,
      planReminderEnabled: flag('plan_reminder_enabled', d.planReminderEnabled),
      planReminderHour: number('plan_reminder_hour', d.planReminderHour, 23),
      planReminderMinute: number('plan_reminder_minute', d.planReminderMinute, 59),
    );
  }
}
