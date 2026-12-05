import 'package:flutter_test/flutter_test.dart';

import 'package:diet_app/models/food_item.dart';
import 'package:diet_app/models/meal_log.dart';
import 'package:diet_app/services/calorie_calculator.dart';
import 'package:diet_app/services/report_service.dart';

// NOTE: replace "diet_app" with the `name:` in your pubspec.yaml.

MealLog _log(
  double calories, {
  MealType type = MealType.lunch,
  double protein = 0,
  double carbs = 0,
  double fat = 0,
}) =>
    MealLog(
      foodId: 1,
      foodName: 'Test',
      servings: 1,
      calories: calories,
      proteinG: protein,
      carbsG: carbs,
      fatG: fat,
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

  group('Nutrients', () {
    const chickenRice = FoodItem(
      id: 1,
      name: 'Chicken rice',
      category: 'Rice',
      serving: '1 plate',
      caloriesPerServing: 600,
      proteinG: 25,
      carbsG: 80,
      fatG: 20,
    );

    test('portion nutrients scale with servings', () {
      final n = CalorieCalculator.forPortionNutrients(chickenRice, 1.5);
      expect(n.calories, 900);
      expect(n.proteinG, 37.5);
      expect(n.carbsG, 120);
      expect(n.fatG, 30);
    });

    test('portion nutrients reject invalid servings', () {
      expect(() => CalorieCalculator.forPortionNutrients(chickenRice, 0),
          throwsArgumentError);
    });

    test('totalNutrients sums calories and macros', () {
      final n = CalorieCalculator.totalNutrients([
        _log(600, protein: 25, carbs: 80, fat: 20),
        _log(120, protein: 3, carbs: 18, fat: 4),
      ]);
      expect(n.calories, 720);
      expect(n.proteinG, 28);
      expect(n.carbsG, 98);
      expect(n.fatG, 24);
    });

    test('energy shares use 4/4/9 kcal per gram', () {
      // 25 g protein = 100 kcal, 50 g carbs = 200 kcal, 0 g fat.
      const n = Nutrients(proteinG: 25, carbsG: 50, fatG: 0);
      expect(n.macroKcal, 300);
      expect(n.proteinShare, closeTo(1 / 3, 1e-9));
      expect(n.carbsShare, closeTo(2 / 3, 1e-9));
      expect(n.fatShare, 0);
    });

    test('shares are 0 when nothing recorded (no divide by zero)', () {
      expect(Nutrients.zero.proteinShare, 0);
      expect(Nutrients.zero.carbsShare, 0);
      expect(Nutrients.zero.fatShare, 0);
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
    CalorieReport weekWith({required List<DayTotal> days, required List<MealLog> logs}) =>
        CalorieReport(
          period: ReportPeriod.weekly,
          range: DateRange(DateTime(2026, 11, 30), DateTime(2026, 12, 7)),
          days: days,
          logs: logs,
        );

    test('average ignores days with nothing logged', () {
      final report = weekWith(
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

    test('average macros per logged day', () {
      final report = weekWith(
        days: [
          DayTotal(DateTime(2026, 11, 30), 600),
          DayTotal(DateTime(2026, 12, 1), 0),
          DayTotal(DateTime(2026, 12, 2), 700),
        ],
        logs: [
          _log(600, protein: 30, carbs: 80, fat: 20),
          _log(700, protein: 50, carbs: 90, fat: 30),
        ],
      );
      final avg = report.averageNutrientsPerLoggedDay;
      expect(avg.proteinG, 40);
      expect(avg.carbsG, 85);
      expect(avg.fatG, 25);
    });

    test('average macros are zero when nothing was logged', () {
      final report = weekWith(days: [DayTotal(DateTime(2026, 11, 30), 0)], logs: []);
      expect(report.averageNutrientsPerLoggedDay.proteinG, 0);
    });
  });
}
