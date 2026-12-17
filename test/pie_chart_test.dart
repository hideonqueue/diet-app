import 'package:diet_app/models/meal_log.dart';
import 'package:diet_app/screens/pie_chart.dart';
import 'package:diet_app/services/calorie_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('macroSlices', () {
    test('sizes slices by energy: protein 4, carbs 4, fat 9 kcal per gram', () {
      const n = Nutrients(proteinG: 10, carbsG: 20, fatG: 10);
      final slices = macroSlices(n);
      expect(slices.map((s) => s.label), ['Protein', 'Carbs', 'Fat']);
      expect(slices.map((s) => s.value), [40, 80, 90]);
    });

    test('legend shows grams', () {
      final slices = macroSlices(const Nutrients(proteinG: 12.4));
      expect(slices.single.detail, '12 g');
    });

    test('leaves out macros that are zero', () {
      final slices = macroSlices(const Nutrients(proteinG: 5, fatG: 2));
      expect(slices.map((s) => s.label), ['Protein', 'Fat']);
    });

    test('nothing logged gives no slices', () {
      expect(macroSlices(Nutrients.zero), isEmpty);
    });
  });

  group('mealSlices', () {
    test('only meals with calories, in meal order', () {
      final slices = mealSlices({
        MealType.dinner: 700,
        MealType.breakfast: 300,
        MealType.snack: 0,
      });
      expect(slices.map((s) => s.label), ['Breakfast', 'Dinner']);
      expect(slices.map((s) => s.value), [300, 700]);
    });
  });
}
