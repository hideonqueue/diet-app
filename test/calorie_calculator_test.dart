import 'package:flutter_test/flutter_test.dart';

import 'package:diet_app/models/meal_log.dart';
import 'package:diet_app/services/calorie_calculator.dart';
import 'package:diet_app/services/report_service.dart';

// NOTE: replace "diet_app" with the `name:` in your pubspec.yaml.

MealLog _log(double calories, {MealType type = MealType.lunch}) => MealLog(
      foodId: 1,
      foodName: 'Test',
      servings: 1,
      calories: calories,
      mealType: type,
      loggedAt: DateTime(2026, 12, 5, 12),
    );

void main() {
  group('CalorieCalculator', () {
    test('portion calories = per serving x servings', () {
      expect(CalorieCalculator.forPortion(caloriesPerServing: 600, servings: 1.5), 900);
      expect(CalorieCalculator.forPortion(caloriesPerServing: 200, servings: 2), 400);
    });

    test('rejects invalid input', () {
      expect(() => CalorieCalculator.forPortion(caloriesPerServing: 600, servings: 0),
          throwsArgumentError);
      expect(() => CalorieCalculator.forPortion(caloriesPerServing: -1, servings: 1),
          throwsArgumentError);
    });

    test('total sums entries', () {
      expect(CalorieCalculator.total([_log(600), _log(120), _log(300)]), 1020);
      expect(CalorieCalculator.total([]), 0);
    });

    test('remaining and progress', () {
      expect(CalorieCalculator.remaining(goal: 2000, consumed: 1500), 500);
      expect(CalorieCalculator.remaining(goal: 2000, consumed: 2300), -300);
      expect(CalorieCalculator.progress(consumed: 1000, goal: 2000), 0.5);
      expect(CalorieCalculator.progress(consumed: 1000, goal: 0), 0);
    });
  });

  group('ReportService.rangeFor', () {
    // 5 Dec 2026 is a Saturday.
    final anchor = DateTime(2026, 12, 5, 15, 30);

    test('daily', () {
      final r = ReportService.rangeFor(ReportPeriod.daily, anchor);
      expect(r.start, DateTime(2026, 12, 5));
      expect(r.endExclusive, DateTime(2026, 12, 6));
    });

    test('weekly runs Monday to Sunday', () {
      final r = ReportService.rangeFor(ReportPeriod.weekly, anchor);
      expect(r.start, DateTime(2026, 11, 30)); // Monday
      expect(r.endExclusive, DateTime(2026, 12, 7));
    });

    test('monthly covers the whole calendar month', () {
      final r = ReportService.rangeFor(ReportPeriod.monthly, anchor);
      expect(r.start, DateTime(2026, 12, 1));
      expect(r.endExclusive, DateTime(2027, 1, 1));
    });
  });

  group('CalorieReport', () {
    test('average ignores days with nothing logged', () {
      final report = CalorieReport(
        period: ReportPeriod.weekly,
        range: DateRange(DateTime(2026, 11, 30), DateTime(2026, 12, 7)),
        days: [
          DayTotal(DateTime(2026, 11, 30), 1800),
          DayTotal(DateTime(2026, 12, 1), 0),
          DayTotal(DateTime(2026, 12, 2), 2200),
        ],
        logs: [_log(1800), _log(2200)],
      );
      expect(report.totalCalories, 4000);
      expect(report.daysLogged, 2);
      expect(report.averagePerLoggedDay, 2000);
    });
  });
}
