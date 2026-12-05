import '../data/app_database.dart';
import '../models/meal_log.dart';
import 'calorie_calculator.dart';
import 'goal_calculator.dart';

enum ReportPeriod { daily, weekly, monthly }

/// A date range: start (inclusive) to endExclusive.
class DateRange {
  final DateTime start;
  final DateTime endExclusive;
  const DateRange(this.start, this.endExclusive);
}

/// Total calories for one calendar day.
class DayTotal {
  final DateTime date;
  final double calories;
  const DayTotal(this.date, this.calories);
}

class CalorieReport {
  final ReportPeriod period;
  final DateRange range;
  final List<DayTotal> days; // one entry per day in range, including empty days
  final List<MealLog> logs;

  /// Calorie goal and protein target to compare against.
  final DailyTargets targets;

  const CalorieReport({
    required this.period,
    required this.range,
    required this.days,
    required this.logs,
    this.targets = DailyTargets.standard,
  });

  double get totalCalories => CalorieCalculator.total(logs);

  /// Calories + protein + carbs + fat for the whole period.
  Nutrients get totals => CalorieCalculator.totalNutrients(logs);

  int get daysLogged => days.where((d) => d.calories > 0).length;

  /// Average over days that have at least one entry. Days with nothing logged
  /// are left out, otherwise forgetting to log would look like fasting.
  double get averagePerLoggedDay =>
      daysLogged == 0 ? 0 : totalCalories / daysLogged;

  /// Same idea as [averagePerLoggedDay], for calories and macros together.
  Nutrients get averageNutrientsPerLoggedDay =>
      daysLogged == 0 ? Nutrients.zero : totals.scaled(1 / daysLogged);

  Map<MealType, double> get caloriesByMealType {
    final result = <MealType, double>{};
    for (final log in logs) {
      result[log.mealType] = (result[log.mealType] ?? 0) + log.calories;
    }
    return result;
  }
}

class ReportService {
  ReportService({AppDatabase? database})
      : _db = database ?? AppDatabase.instance;

  final AppDatabase _db;

  /// Daily = that day. Weekly = Monday to Sunday containing [anchor].
  /// Monthly = the calendar month containing [anchor].
  static DateRange rangeFor(ReportPeriod period, DateTime anchor) {
    final day = DateTime(anchor.year, anchor.month, anchor.day);
    switch (period) {
      case ReportPeriod.daily:
        return DateRange(day, DateTime(day.year, day.month, day.day + 1));
      case ReportPeriod.weekly:
        final monday = DateTime(day.year, day.month, day.day - (day.weekday - 1));
        return DateRange(monday, DateTime(monday.year, monday.month, monday.day + 7));
      case ReportPeriod.monthly:
        return DateRange(
          DateTime(day.year, day.month, 1),
          DateTime(day.year, day.month + 1, 1),
        );
    }
  }

  Future<CalorieReport> build(ReportPeriod period, DateTime anchor) async {
    final range = rangeFor(period, anchor);
    final logs = await _db.getLogsBetween(range.start, range.endExclusive);

    final perDay = <DateTime, double>{};
    for (final log in logs) {
      final d = DateTime(log.loggedAt.year, log.loggedAt.month, log.loggedAt.day);
      perDay[d] = (perDay[d] ?? 0) + log.calories;
    }

    final days = <DayTotal>[];
    for (var d = range.start;
        d.isBefore(range.endExclusive);
        d = DateTime(d.year, d.month, d.day + 1)) {
      days.add(DayTotal(d, perDay[d] ?? 0));
    }

    final profile = await _db.getProfile();
    final targets = profile == null
        ? DailyTargets.standard
        : GoalCalculator.calculate(profile).targets;

    return CalorieReport(
      period: period,
      range: range,
      days: days,
      logs: logs,
      targets: targets,
    );
  }
}
