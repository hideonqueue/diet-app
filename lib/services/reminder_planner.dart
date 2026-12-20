import '../models/meal_log.dart';
import '../models/planned_meal.dart';
import '../models/user_settings.dart';
import 'dietary_checker.dart';

/// One notification to schedule.
class PlannedReminder {
  const PlannedReminder({
    required this.id,
    required this.when,
    required this.title,
    required this.body,
    required this.payload,
  });

  final int id;
  final DateTime when;
  final String title;
  final String body;

  /// "log" opens the Log tab, "plan" opens the Plan tab.
  final String payload;

  @override
  String toString() => '$id $when $title: $body';
}

/// Works out which reminders to show over the next few days. Kept free of
/// any plugin so it can be tested.
///
/// Reminders are rebuilt whenever meals, plans or settings change, so:
///  - a meal reminder mentions that day's planned food, with an alert if a
///    planned food clashes with the user's allergies or diet;
///  - today's reminder is skipped once that meal has been logged;
///  - the evening "plan tomorrow" reminder is skipped once tomorrow has a plan.
class ReminderPlanner {
  /// How many days ahead to schedule. iOS allows 64 pending notifications,
  /// and 7 days x 5 reminders stays well under that.
  static const int days = 7;

  static List<PlannedReminder> build({
    required UserSettings settings,
    required DateTime now,
    required Map<String, List<PlannedMeal>> plansByDay,
    required Set<MealType> loggedToday,
    required DietaryChecker checker,
  }) {
    if (!settings.remindersEnabled) return const [];
    final today = DateTime(now.year, now.month, now.day);
    final result = <PlannedReminder>[];

    for (var d = 0; d < days; d++) {
      final day = DateTime(today.year, today.month, today.day + d);
      final plans = plansByDay[PlannedMeal.dateKey(day)] ?? const [];

      for (final r in settings.mealReminders) {
        if (!r.enabled) continue;
        final when = DateTime(day.year, day.month, day.day, r.hour, r.minute);
        if (!when.isAfter(now)) continue;
        if (d == 0 && loggedToday.contains(r.meal)) continue;

        final planned = plans.where((p) => p.mealType == r.meal).toList();
        result.add(PlannedReminder(
          id: d * 10 + r.meal.index,
          when: when,
          title: _title(r.meal),
          body: _body(r.meal, planned, checker),
          payload: 'log',
        ));
      }

      if (settings.planReminderEnabled) {
        final when = DateTime(day.year, day.month, day.day,
            settings.planReminderHour, settings.planReminderMinute);
        final tomorrow = DateTime(day.year, day.month, day.day + 1);
        final tomorrowPlanned =
            (plansByDay[PlannedMeal.dateKey(tomorrow)] ?? const []).isNotEmpty;
        if (when.isAfter(now) && !tomorrowPlanned) {
          result.add(PlannedReminder(
            id: d * 10 + 5,
            when: when,
            title: "Plan tomorrow's meals",
            body: 'A quick plan makes it easier to eat well tomorrow.',
            payload: 'plan',
          ));
        }
      }
    }
    return result;
  }

  static String _title(MealType meal) => switch (meal) {
        MealType.breakfast => 'Breakfast time',
        MealType.lunch => 'Lunch time',
        MealType.dinner => 'Dinner time',
        MealType.snack => 'Snack time',
      };

  static String _body(
      MealType meal, List<PlannedMeal> planned, DietaryChecker checker) {
    if (planned.isEmpty) {
      return "Don't forget to log your ${meal.label.toLowerCase()}.";
    }
    final names = planned.map((p) => p.foodName).join(', ');
    final alerts = <String>[];
    for (final p in planned) {
      final avoid = checker
          .checkNamed(p.foodName)
          .where((w) => w.level == WarningLevel.avoid)
          .toList();
      if (avoid.isNotEmpty) alerts.add('${p.foodName}: ${avoid.first.reason}');
    }
    final base = 'Planned: $names. Tap to log it.';
    return alerts.isEmpty ? base : '⚠ ${alerts.join('; ')}. $base';
  }
}
