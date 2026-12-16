import 'package:diet_app/data/app_database.dart';
import 'package:diet_app/models/meal_log.dart';
import 'package:diet_app/models/user_profile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Meals and profiles must belong to the logged-in user only.
void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late AppDatabase db;
  setUp(() => db = AppDatabase.forTesting(inMemoryDatabasePath));
  tearDown(() => db.close());

  final noon = DateTime(2026, 12, 2, 12);

  MealLog meal(String name, double kcal) => MealLog(
        foodId: 1,
        foodName: name,
        servings: 1,
        calories: kcal,
        mealType: MealType.lunch,
        loggedAt: noon,
      );

  Future<List<MealLog>> today() => db.getLogsBetween(
      DateTime(2026, 12, 2), DateTime(2026, 12, 3));

  test('each user only sees their own meals', () async {
    db.activeUserId = 1;
    await db.insertMealLog(meal('Laksa', 590));
    db.activeUserId = 2;
    await db.insertMealLog(meal('Nasi lemak', 650));

    expect((await today()).map((m) => m.foodName), ['Nasi lemak']);
    db.activeUserId = 1;
    expect((await today()).map((m) => m.foodName), ['Laksa']);
  });

  test("a user cannot delete someone else's meal", () async {
    db.activeUserId = 1;
    await db.insertMealLog(meal('Laksa', 590));
    final id = (await today()).single.id!;

    db.activeUserId = 2;
    await db.deleteMealLog(id);

    db.activeUserId = 1;
    expect(await today(), hasLength(1));
  });

  test('each user has their own profile', () async {
    const p = UserProfile(
        age: 30,
        sex: Sex.male,
        heightCm: 175,
        weightKg: 70,
        activity: ActivityLevel.moderate,
        goal: GoalType.maintain);

    db.activeUserId = 1;
    await db.saveProfile(p);
    expect(await db.getProfile(), isNotNull);

    db.activeUserId = 2;
    expect(await db.getProfile(), isNull);
  });

  test('reading data with nobody logged in fails loudly', () async {
    db.activeUserId = null;
    expect(() => db.getProfile(), throwsStateError);
  });

  test('claimLegacyData hands pre-account meals to the first user', () async {
    db.activeUserId = 0; // how data looked before accounts existed
    await db.insertMealLog(meal('Old meal', 300));

    await db.claimLegacyData(7);
    db.activeUserId = 7;
    expect((await today()).map((m) => m.foodName), ['Old meal']);
  });
}
