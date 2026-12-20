import 'dart:convert';

import 'package:diet_app/models/meal_log.dart';
import 'package:diet_app/services/food_recognition_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('compareVarieties sends restrictions and reads varieties', () async {
    late Map<String, dynamic> sent;
    final service = FoodRecognitionService(client: MockClient((req) async {
      expect(req.url.path, '/compare-varieties');
      sent = jsonDecode(req.body) as Map<String, dynamic>;
      return http.Response(
          jsonEncode({
            'dish': 'Chicken rice',
            'varieties': [
              {'name': 'Steamed', 'db_name': 'Chicken rice', 'calories': 600, 'protein_g': 25},
              {'name': 'Broken', 'calories': 'abc'},
              'not a map',
            ],
            'healthiest': 'Steamed',
            'summary': 'Steamed is lighter.',
          }),
          200);
    }));
    final r = await service.compareVarieties('chicken rice',
        candidates: ['Chicken rice'], allergens: ['peanuts'], diet: 'halal');
    expect(sent['allergens'], ['peanuts']);
    expect(sent['diet'], 'halal');
    expect(r.varieties, hasLength(1));
    expect(r.varieties.first.dbName, 'Chicken rice');
    expect(r.varieties.first.estimate.calories, 600);
    expect(r.healthiest, 'Steamed');
  });

  test('parseMeal reads foods, servings and meal type', () async {
    final service = FoodRecognitionService(client: MockClient((req) async {
      return http.Response(
          jsonEncode({
            'items': [
              {'name': 'Chicken rice', 'db_name': 'Chicken rice', 'servings': 2},
              {'name': 'Otah', 'servings': 0, 'estimate': {'serving': '1 piece', 'calories': 60}},
              {'name': 'Nothing', 'estimate': null},
            ],
            'meal_type': 'lunch',
          }),
          200);
    }));
    final m = await service.parseMeal('two chicken rice and otah for lunch');
    expect(m.items.map((i) => i.name), ['Chicken rice', 'Otah']);
    expect(m.items.first.servings, 2);
    expect(m.items.last.servings, 1);
    expect(m.items.last.estimate!.toFood('Otah').category, 'AI estimate');
    expect(m.mealType, MealType.lunch);
  });

  test('an old backend without the endpoint gives a clear message', () async {
    final service = FoodRecognitionService(
        client: MockClient((_) async => http.Response('{"detail":"Not Found"}', 404)));
    await expectLater(
      service.parseMeal('kopi'),
      throwsA(isA<FoodRecognitionException>()
          .having((e) => e.message, 'message', contains('may need to be updated'))),
    );
  });
}
