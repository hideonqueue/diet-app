import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/food_item.dart';
import '../models/meal_log.dart';
import '../models/user_profile.dart';
import '../models/user_settings.dart';
import 'seed_foods.dart';
import '../models/planned_meal.dart';

/// Single access point to the local SQLite database.
class AppDatabase {
  AppDatabase._() : _pathOverride = null;
  static final AppDatabase instance = AppDatabase._();

  /// Tests only: open the database at [path] (e.g. inMemoryDatabasePath).
  @visibleForTesting
  AppDatabase.forTesting(String path) : _pathOverride = path;

  final String? _pathOverride;

  /// Version 1: calories only. Version 2: adds protein, carbs and fat.
  /// Version 3: adds more starter foods (see seed_foods.dart).
  /// Version 4: adds the user_profile table (profile and goals).
  /// Version 5: adds accounts (user_account, premium_membership), and makes
  /// meal_logs and user_profile belong to a user (user_id).
  /// Version 6: adds planned_meals.
  /// Version 7: adds allergens and medical conditions to the profile, and
  /// the user_settings table (recommendation and reminder settings).
  /// Raise this number whenever you add foods to seedFoods.
  static const int _dbVersion = 7;

  /// Bumps every time meal logs change, so screens (e.g. reports) can refresh.
  final ValueNotifier<int> changes = ValueNotifier<int>(0);

  /// Whose data the meal and profile methods below read and write.
  /// AuthService sets this on login and clears it on logout.
  int? activeUserId;

  int get _uid {
    final id = activeUserId;
    if (id == null) throw StateError('No user is logged in.');
    return id;
  }

  Database? _db;
  Future<Database> get database async => _db ??= await _open();
  Future<Database> get _database => database;

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  Future<Database> _open() async {
    final path = _pathOverride ?? join(await getDatabasesPath(), 'diet_app.db');
    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE foods(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        serving TEXT NOT NULL,
        calories REAL NOT NULL,
        protein REAL NOT NULL DEFAULT 0,
        carbs REAL NOT NULL DEFAULT 0,
        fat REAL NOT NULL DEFAULT 0
      )''');
    await db.execute('''
      CREATE TABLE meal_logs(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL DEFAULT 0,
        food_id INTEGER NOT NULL,
        food_name TEXT NOT NULL,
        servings REAL NOT NULL,
        calories REAL NOT NULL,
        protein REAL NOT NULL DEFAULT 0,
        carbs REAL NOT NULL DEFAULT 0,
        fat REAL NOT NULL DEFAULT 0,
        meal_type TEXT NOT NULL,
        logged_at TEXT NOT NULL,
        FOREIGN KEY(food_id) REFERENCES foods(id)
      )''');
    await db.execute(
        'CREATE INDEX idx_meal_logs_user_logged_at ON meal_logs(user_id, logged_at)');
    await _createProfileTable(db);
    await _createAccountTables(db);
    await _createPlannedMealsTable(db);
    await _createSettingsTable(db);

    final batch = db.batch();
    for (final food in seedFoods) {
      batch.insert('foods', food);
    }
    await batch.commit(noResult: true);
  }

  /// Runs when an existing database (e.g. already on your phone) is older
  /// than [_dbVersion]. Keeps all logged meals.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      const columns = ['protein', 'carbs', 'fat'];

      // 1. Add the new columns to both tables.
      for (final col in columns) {
        await db.execute('ALTER TABLE foods ADD COLUMN $col REAL NOT NULL DEFAULT 0');
        await db.execute('ALTER TABLE meal_logs ADD COLUMN $col REAL NOT NULL DEFAULT 0');
      }

      // 2. Fill in the macros for the starter foods.
      for (final food in seedFoods) {
        await db.update(
          'foods',
          {'protein': food['protein'], 'carbs': food['carbs'], 'fat': food['fat']},
          where: 'name = ?',
          whereArgs: [food['name']],
        );
      }

      // 3. Work out macros for meals logged before this update
      //    (food's per-serving value x servings eaten).
      for (final col in columns) {
        await db.execute('''
          UPDATE meal_logs SET $col = servings * COALESCE(
            (SELECT f.$col FROM foods f WHERE f.id = meal_logs.food_id), 0)''');
      }
    }

    if (oldVersion < 3) {
      // Add any starter food the phone doesn't have yet. Matched by name, so
      // existing foods (and everything already logged) are left untouched.
      final batch = db.batch();
      for (final food in seedFoods) {
        batch.rawInsert(
          'INSERT INTO foods(name, category, serving, calories, protein, carbs, fat) '
          'SELECT ?, ?, ?, ?, ?, ?, ? '
          'WHERE NOT EXISTS (SELECT 1 FROM foods WHERE name = ?)',
          [
            food['name'],
            food['category'],
            food['serving'],
            food['calories'],
            food['protein'],
            food['carbs'],
            food['fat'],
            food['name'],
          ],
        );
      }
      await batch.commit(noResult: true);
    }

    if (oldVersion < 4) {
      // Creates the per-user shape directly, so nothing to convert below.
      await _createProfileTable(db);
    }

    if (oldVersion < 5) {
      await _createAccountTables(db);

      // Meals logged before accounts existed get user_id 0 (nobody).
      // The first account to register adopts them (claimLegacyData).
      await db.execute(
          'ALTER TABLE meal_logs ADD COLUMN user_id INTEGER NOT NULL DEFAULT 0');
      await db.execute(
          'CREATE INDEX idx_meal_logs_user_logged_at ON meal_logs(user_id, logged_at)');

      if (oldVersion >= 4) {
        // v4 profile table allowed only id = 1. SQLite cannot change that
        // rule in place, so build the new table, copy the row, swap.
        await _createProfileTable(db, name: 'user_profile_new');
        await db.execute('''
          INSERT INTO user_profile_new(user_id, age, sex, height_cm, weight_kg,
              activity, goal, dietary_preference, allergies)
          SELECT 0, age, sex, height_cm, weight_kg,
              activity, goal, dietary_preference, allergies
          FROM user_profile''');
        await db.execute('DROP TABLE user_profile');
        await db.execute('ALTER TABLE user_profile_new RENAME TO user_profile');
      }
    }
    if (oldVersion < 6) {
      await _createPlannedMealsTable(db);
    }
    if (oldVersion < 7) {
      // A v4/v5 upgrade above already built the table with these columns.
      final cols = await db.rawQuery('PRAGMA table_info(user_profile)');
      final names = cols.map((c) => c['name']).toSet();
      if (!names.contains('allergens')) {
        await db.execute(
            "ALTER TABLE user_profile ADD COLUMN allergens TEXT NOT NULL DEFAULT ''");
      }
      if (!names.contains('medical_conditions')) {
        await db.execute(
            "ALTER TABLE user_profile ADD COLUMN medical_conditions TEXT NOT NULL DEFAULT ''");
      }
      await _createSettingsTable(db);
    }
  }

  /// One row per user: their settings as JSON (see models/user_settings.dart).
  Future<void> _createSettingsTable(Database db) => db.execute('''
    CREATE TABLE IF NOT EXISTS user_settings(
      user_id INTEGER PRIMARY KEY,
      data TEXT NOT NULL
    )''');

  Future<void> _createAccountTables(Database db) async {
    await db.execute('''
      CREATE TABLE user_account(
        user_id INTEGER PRIMARY KEY AUTOINCREMENT,
        email TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL,
        display_name TEXT NOT NULL,
        role TEXT NOT NULL DEFAULT 'normal',
        account_status TEXT NOT NULL DEFAULT 'active',
        registered_at TEXT NOT NULL,
        last_login_at TEXT
      )''');
    await db.execute('''
      CREATE TABLE premium_membership(
        membership_id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL REFERENCES user_account(user_id),
        start_date TEXT NOT NULL,
        end_date TEXT,
        is_active INTEGER NOT NULL DEFAULT 1
      )''');
  }

  /// Gives meals and a profile saved before accounts existed (user_id 0)
  /// to [userId].
  Future<void> claimLegacyData(int userId) async {
    final db = await _database;
    await db.update('meal_logs', {'user_id': userId}, where: 'user_id = 0');
    await db.update('user_profile', {'user_id': userId}, where: 'user_id = 0');
    changes.value++;
  }

  /// One row per user: that user's profile.
  Future<void> _createProfileTable(Database db, {String name = 'user_profile'}) =>
      db.execute('''
    CREATE TABLE IF NOT EXISTS $name(
      user_id INTEGER PRIMARY KEY,
      age INTEGER NOT NULL,
      sex TEXT NOT NULL,
      height_cm REAL NOT NULL,
      weight_kg REAL NOT NULL,
      activity TEXT NOT NULL,
      goal TEXT NOT NULL,
      dietary_preference TEXT NOT NULL,
      allergies TEXT NOT NULL DEFAULT '',
      allergens TEXT NOT NULL DEFAULT '',
      medical_conditions TEXT NOT NULL DEFAULT ''
    )''');


  // ---- Meal planning table ----

  Future<void> _createPlannedMealsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS planned_meals(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        food_id INTEGER NOT NULL,
        food_name TEXT NOT NULL,
        servings REAL NOT NULL CHECK(servings > 0),
        calories REAL NOT NULL,
        protein REAL NOT NULL DEFAULT 0,
        carbs REAL NOT NULL DEFAULT 0,
        fat REAL NOT NULL DEFAULT 0,
        meal_type TEXT NOT NULL,
        planned_date TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_planned_meals_user_date
      ON planned_meals(user_id, planned_date)
    ''');
  }


  // ---- Foods ----

  Future<List<FoodItem>> searchFoods(String query) async {
    final db = await _database;
    final q = query.trim();
    final rows = await db.query(
      'foods',
      where: q.isEmpty ? null : 'name LIKE ?',
      whereArgs: q.isEmpty ? null : ['%$q%'],
      orderBy: 'name',
    );
    return rows.map(FoodItem.fromMap).toList();
  }

  /// The food called exactly [name] (ignoring case), or null.
  Future<FoodItem?> findFoodByName(String name) async {
    final db = await _database;
    final rows = await db.query('foods',
        where: 'name = ? COLLATE NOCASE', whereArgs: [name.trim()], limit: 1);
    return rows.isEmpty ? null : FoodItem.fromMap(rows.first);
  }

  /// Adds a food (e.g. an AI estimate the user wants to log) and returns it
  /// with its new id. If a food with the same name exists, returns that one.
  Future<FoodItem> addFood(FoodItem food) async {
    final existing = await findFoodByName(food.name);
    if (existing != null) return existing;
    final db = await _database;
    final id = await db.insert('foods', {
      'name': food.name.trim(),
      'category': food.category,
      'serving': food.serving,
      'calories': food.caloriesPerServing,
      'protein': food.proteinG,
      'carbs': food.carbsG,
      'fat': food.fatG,
    });
    return FoodItem(
      id: id,
      name: food.name.trim(),
      category: food.category,
      serving: food.serving,
      caloriesPerServing: food.caloriesPerServing,
      proteinG: food.proteinG,
      carbsG: food.carbsG,
      fatG: food.fatG,
    );
  }

  /// Both foods by id (US24). A food that no longer exists is left out.
  Future<Map<int, FoodItem>> getNutritionalValues(int food1Id, int food2Id) async {
    final db = await _database;
    final rows = await db.query(
      'foods',
      where: 'id IN (?, ?)',
      whereArgs: [food1Id, food2Id],
    );
    final foods = rows.map(FoodItem.fromMap);
    return {for (final food in foods) food.id!: food};
  }

  // ---- Profile ----

  /// The logged-in user's profile, or null if they haven't filled one in yet.
  Future<UserProfile?> getProfile() async {
    final db = await _database;
    final rows = await db
        .query('user_profile', where: 'user_id = ?', whereArgs: [_uid], limit: 1);
    return rows.isEmpty ? null : UserProfile.fromMap(rows.first);
  }

  /// Creates or replaces the profile. Also refreshes the reports.
  Future<void> saveProfile(UserProfile profile) async {
    final db = await _database;
    await db.insert(
      'user_profile',
      {...profile.toMap(), 'user_id': _uid},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    changes.value++;
  }

  // ---- Settings ----

  /// The logged-in user's settings, or defaults if none are saved yet.
  Future<UserSettings> getSettings() async {
    final db = await _database;
    final rows = await db.query('user_settings',
        where: 'user_id = ?', whereArgs: [_uid], limit: 1);
    if (rows.isEmpty) return const UserSettings();
    return UserSettings.fromJsonString(rows.first['data'] as String);
  }

  Future<void> saveSettings(UserSettings settings) async {
    final db = await _database;
    await db.insert(
      'user_settings',
      {'user_id': _uid, 'data': settings.toJsonString()},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    changes.value++;
  }

  // ---- Meal logs ----

  Future<void> insertMealLog(MealLog log) async {
    final db = await _database;
    await db.insert('meal_logs', {...log.toMap(), 'user_id': _uid});
    changes.value++;
  }

  Future<void> deleteMealLog(int id) async {
    final db = await _database;
    await db.delete('meal_logs',
        where: 'id = ? AND user_id = ?', whereArgs: [id, _uid]);
    changes.value++;
  }

  /// Logs with start <= loggedAt < endExclusive, oldest first.
  Future<List<MealLog>> getLogsBetween(DateTime start, DateTime endExclusive) async {
    final db = await _database;
    final rows = await db.query(
      'meal_logs',
      where: 'user_id = ? AND logged_at >= ? AND logged_at < ?',
      whereArgs: [
        _uid,
        start.toIso8601String(),
        endExclusive.toIso8601String(),
      ],
      orderBy: 'logged_at',
    );
    return rows.map(MealLog.fromMap).toList();
  }

  // ---- Planned Meals ----

  /// Save a planned meal for the logged-in user.
  Future<void> insertPlannedMeal(PlannedMeal meal) async {
    final userId = _uid;
    final db = await _database;

    await db.insert(
      'planned_meals',
      {
        ...meal.toMap(),
        'user_id': userId,
      },
    );

    changes.value++;
  }

  /// Get the logged-in user's planned meals for a date.
  Future<List<PlannedMeal>> getPlannedMealsForDate(
    DateTime date,
  ) async {
    final userId = _uid;
    final db = await _database;

    final rows = await db.query(
      'planned_meals',
      where: 'user_id = ? AND planned_date = ?',
      whereArgs: [
        userId,
        PlannedMeal.dateKey(date),
      ],
      orderBy: 'id',
    );

    return rows.map(PlannedMeal.fromMap).toList();
  }

  /// Delete a planned meal belonging to the logged-in user.
  Future<void> deletePlannedMeal(int id) async {
    final db = await _database;

    final deletedRows = await db.delete(
      'planned_meals',
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, _uid],
    );

    if (deletedRows > 0) {
      changes.value++;
    }
  }

  /// Update an existing planned meal for the logged-in user.
  Future<void> updatePlannedMeal(PlannedMeal meal) async {
    if (meal.id == null) {
      throw ArgumentError('Planned meal must have an ID.');
    }

    if (!meal.servings.isFinite || meal.servings <= 0) {
      throw ArgumentError('Servings must be positive.');
    }

    final db = await _database;

    final values = Map<String, Object?>.from(meal.toMap());
    values.remove('id');

    final updatedRows = await db.update(
      'planned_meals',
      values,
      where: 'id = ? AND user_id = ?',
      whereArgs: [meal.id, _uid],
    );

    if (updatedRows == 0) {
      throw StateError('Planned meal not found.');
    }

    changes.value++;
  }
}
