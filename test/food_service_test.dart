import 'package:diet_app/data/app_database.dart';
import 'package:diet_app/services/food_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// US24 - Compare Food Nutritional Values.
void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late AppDatabase db;
  late FoodService service;

  setUp(() {
    db = AppDatabase.forTesting(inMemoryDatabasePath);
    service = FoodService(db);
  });
  tearDown(() => db.close());

  Future<int> idOf(String name) async =>
      (await service.searchFood(name)).firstWhere((f) => f.name == name).id!;

  test('searchFood returns matching foods, or none', () async {
    final names = (await service.searchFood('laksa')).map((f) => f.name);
    expect(names, contains('Laksa'));
    expect(await service.searchFood('no such food'), isEmpty);
  });

  test('compares both foods using their own serving sizes', () async {
    final c = await service.compareFoods(
        await idOf('Chicken rice'), await idOf('Laksa'), 1.5, 2);

    expect(c.first.food.name, 'Chicken rice');
    expect(c.first.nutrients.calories, 900);
    expect(c.first.nutrients.proteinG, 37.5);
    expect(c.first.nutrients.carbsG, 120);
    expect(c.first.nutrients.fatG, 30);

    expect(c.second.food.name, 'Laksa');
    expect(c.second.nutrients.calories, 1180);
    expect(c.second.nutrients.proteinG, 42);
    expect(c.second.nutrients.carbsG, 122);
    expect(c.second.nutrients.fatG, 58);
  });

  test('keeps the order the foods were chosen in', () async {
    final c = await service.compareFoods(
        await idOf('Laksa'), await idOf('Chicken rice'), 1, 1);
    expect(c.first.food.name, 'Laksa');
    expect(c.second.food.name, 'Chicken rice');
  });

  test('same food with two serving sizes', () async {
    final id = await idOf('Laksa');
    final c = await service.compareFoods(id, id, 1, 2);
    expect(c.first.nutrients.calories, 590);
    expect(c.second.nutrients.calories, 1180);
  });

  test('a food missing from the database is reported', () async {
    final id = await idOf('Laksa');
    await expectLater(service.compareFoods(id, 999999, 1, 1),
        throwsA(isA<FoodNotFoundException>()));
    await expectLater(service.compareFoods(999999, id, 1, 1),
        throwsA(isA<FoodNotFoundException>()));
  });
}
