import 'package:diet_app/data/app_database.dart';
import 'package:diet_app/models/dietary.dart';
import 'package:diet_app/models/meal_log.dart';
import 'package:diet_app/models/planned_meal.dart';
import 'package:diet_app/models/user_profile.dart';
import 'package:diet_app/models/user_settings.dart';
import 'package:diet_app/services/dietary_checker.dart';
import 'package:diet_app/services/reminder_planner.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

PlannedMeal planned(String name, MealType type, DateTime day) => PlannedMeal(
    foodId: 1, foodName: name, servings: 1, calories: 500, proteinG: 20,
    carbsG: 60, fatG: 15, mealType: type, plannedDate: day);

void main() {
  group('settings', () {
    test('round trip through JSON', () {
      const s = UserSettings(
        focus: RecommendationFocus.lowSalt,
        preferredCategories: {'Rice'},
        hiddenFoods: {'Laksa'},
        remindersEnabled: true,
        planReminderEnabled: true,
        planReminderHour: 20,
      );
      final back = UserSettings.fromJsonString(s.toJsonString());
      expect(back.focus, RecommendationFocus.lowSalt);
      expect(back.preferredCategories, {'Rice'});
      expect(back.hiddenFoods, {'Laksa'});
      expect(back.remindersEnabled, isTrue);
      expect(back.planReminderHour, 20);
      expect(back.mealReminders, hasLength(4));
    });

    test('broken or old JSON falls back to defaults', () {
      expect(UserSettings.fromJsonString('nonsense').focus, RecommendationFocus.balanced);
      final s = UserSettings.fromJsonString(
          '{"focus":"gone","meal_reminders":[{"meal":"lunch","hour":99,"minute":0}],"plan_reminder_hour":"x"}');
      expect(s.focus, RecommendationFocus.balanced);
      expect(s.mealReminders.firstWhere((r) => r.meal == MealType.lunch).hour, 12);
      expect(s.planReminderHour, 21);
    });
  });

  group('database', () {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    late AppDatabase db;
    setUp(() => db = AppDatabase.forTesting(inMemoryDatabasePath));
    tearDown(() => db.close());

    test('settings are per user', () async {
      db.activeUserId = 1;
      await db.saveSettings(const UserSettings(hiddenFoods: {'Laksa'}));
      db.activeUserId = 2;
      expect((await db.getSettings()).hiddenFoods, isEmpty);
      db.activeUserId = 1;
      expect((await db.getSettings()).hiddenFoods, {'Laksa'});
    });

    test('profile saves allergens and conditions', () async {
      db.activeUserId = 1;
      await db.saveProfile(const UserProfile(
          age: 40, sex: Sex.male, heightCm: 170, weightKg: 80,
          activity: ActivityLevel.light, goal: GoalType.lose,
          allergens: {Allergen.peanut}, conditions: {MedicalCondition.diabetes}));
      final p = await db.getProfile();
      expect(p!.allergens, {Allergen.peanut});
      expect(p.conditions, {MedicalCondition.diabetes});
    });

    test('addFood reuses an existing name and findFoodByName ignores case', () async {
      final existing = await db.findFoodByName('chicken RICE');
      expect(existing?.name, 'Chicken rice');
      final added = await db.addFood(existing!);
      expect(added.id, existing.id);
    });
  });

  group('reminder planner', () {
    final now = DateTime(2026, 12, 20, 10, 0); // 10 am
    const settings = UserSettings(remindersEnabled: true, planReminderEnabled: true);

    List<PlannedReminder> build({
      UserSettings s = settings,
      Map<String, List<PlannedMeal>> plans = const {},
      Set<MealType> logged = const {},
      UserProfile? profile,
    }) =>
        ReminderPlanner.build(
            settings: s, now: now, plansByDay: plans, loggedToday: logged,
            checker: DietaryChecker(profile));

    test('nothing when reminders are off', () {
      expect(build(s: const UserSettings()), isEmpty);
    });

    test('skips past times and meals already logged today', () {
      final today = build(logged: {MealType.lunch})
          .where((r) => r.when.day == 20)
          .map((r) => r.title)
          .toList();
      expect(today, isNot(contains('Breakfast time'))); // 8 am already passed
      expect(today, isNot(contains('Lunch time'))); // logged
      expect(today, contains('Dinner time'));
    });

    test('covers 7 days with unique ids', () {
      final r = build();
      expect(r.map((x) => x.id).toSet(), hasLength(r.length));
      expect(r.map((x) => x.when.day).toSet(), hasLength(7));
      expect(r.length, lessThan(64)); // iOS limit
    });

    test('mentions planned food and alerts about allergies', () {
      final tomorrow = DateTime(2026, 12, 21);
      final r = build(
        plans: {PlannedMeal.dateKey(tomorrow): [planned('Laksa', MealType.lunch, tomorrow)]},
        profile: const UserProfile(
            age: 30, sex: Sex.female, heightCm: 160, weightKg: 55,
            activity: ActivityLevel.light, goal: GoalType.maintain,
            allergens: {Allergen.shellfish}),
      );
      final lunch = r.firstWhere((x) => x.when.day == 21 && x.title == 'Lunch time');
      expect(lunch.body, contains('Planned: Laksa'));
      expect(lunch.body, contains('⚠ Laksa: Contains shellfish (allergy)'));
      // Tomorrow is planned, so no "plan tomorrow" reminder tonight.
      expect(r.where((x) => x.when.day == 20 && x.payload == 'plan'), isEmpty);
      expect(r.where((x) => x.when.day == 21 && x.payload == 'plan'), hasLength(1));
    });
  });
}
