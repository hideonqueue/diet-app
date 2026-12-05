import 'package:flutter_test/flutter_test.dart';

import 'package:diet_app/data/seed_foods.dart';

void main() {
  group('seedFoods', () {
    test('has no duplicate names', () {
      final names = seedFoods.map((f) => f['name'] as String).toList();
      expect(names.toSet().length, names.length);
    });

    test('every food has valid, non-negative numbers', () {
      for (final f in seedFoods) {
        final name = f['name'] as String;
        expect((f['name'] as String).trim(), isNotEmpty, reason: 'name');
        expect((f['category'] as String).trim(), isNotEmpty, reason: name);
        expect((f['serving'] as String).trim(), isNotEmpty, reason: name);
        expect((f['calories'] as num) >= 0, isTrue, reason: '$name calories');
        expect((f['protein'] as num) >= 0, isTrue, reason: '$name protein');
        expect((f['carbs'] as num) >= 0, isTrue, reason: '$name carbs');
        expect((f['fat'] as num) >= 0, isTrue, reason: '$name fat');
      }
    });

    test('calories roughly match the macros (catches typos)', () {
      for (final f in seedFoods) {
        final kcal = (f['calories'] as num).toDouble();
        final macroKcal = (f['protein'] as num) * 4 +
            (f['carbs'] as num) * 4 +
            (f['fat'] as num) * 9;
        // Skip near-zero foods like black coffee, where rounding dominates.
        if (macroKcal < 20) continue;
        final ratio = kcal / macroKcal;
        expect(ratio, inInclusiveRange(0.75, 1.3), reason: f['name'] as String);
      }
    });
  });
}
