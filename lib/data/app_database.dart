import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/food_item.dart';
import '../models/meal_log.dart';
import '../models/user_profile.dart';
import 'seed_foods.dart';

/// Single access point to the local SQLite database.
class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  /// Version 1: calories only. Version 2: adds protein, carbs and fat.
  /// Version 3: adds more starter foods (see seed_foods.dart).
  /// Version 4: adds the user_profile table (profile and goals).
  /// Raise this number whenever you add foods to seedFoods.
  static const int _dbVersion = 4;

  /// Bumps every time meal logs change, so screens (e.g. reports) can refresh.
  final ValueNotifier<int> changes = ValueNotifier<int>(0);

  Database? _db;
  Future<Database> get _database async => _db ??= await _open();

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'diet_app.db');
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
    await db.execute('CREATE INDEX idx_meal_logs_logged_at ON meal_logs(logged_at)');
    await _createProfileTable(db);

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
      await _createProfileTable(db);
    }
  }

  /// One row at most (id is always 1): the user's profile.
  Future<void> _createProfileTable(Database db) => db.execute('''
    CREATE TABLE IF NOT EXISTS user_profile(
      id INTEGER PRIMARY KEY CHECK (id = 1),
      age INTEGER NOT NULL,
      sex TEXT NOT NULL,
      height_cm REAL NOT NULL,
      weight_kg REAL NOT NULL,
      activity TEXT NOT NULL,
      goal TEXT NOT NULL,
      dietary_preference TEXT NOT NULL,
      allergies TEXT NOT NULL DEFAULT ''
    )''');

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

  // ---- Profile ----

  /// The saved profile, or null if the user hasn't filled one in yet.
  Future<UserProfile?> getProfile() async {
    final db = await _database;
    final rows = await db.query('user_profile', where: 'id = 1', limit: 1);
    return rows.isEmpty ? null : UserProfile.fromMap(rows.first);
  }

  /// Creates or replaces the profile. Also refreshes the reports.
  Future<void> saveProfile(UserProfile profile) async {
    final db = await _database;
    await db.insert(
      'user_profile',
      profile.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    changes.value++;
  }

  // ---- Meal logs ----

  Future<void> insertMealLog(MealLog log) async {
    final db = await _database;
    await db.insert('meal_logs', log.toMap());
    changes.value++;
  }

  Future<void> deleteMealLog(int id) async {
    final db = await _database;
    await db.delete('meal_logs', where: 'id = ?', whereArgs: [id]);
    changes.value++;
  }

  /// Logs with start <= loggedAt < endExclusive, oldest first.
  Future<List<MealLog>> getLogsBetween(DateTime start, DateTime endExclusive) async {
    final db = await _database;
    final rows = await db.query(
      'meal_logs',
      where: 'logged_at >= ? AND logged_at < ?',
      whereArgs: [start.toIso8601String(), endExclusive.toIso8601String()],
      orderBy: 'logged_at',
    );
    return rows.map(MealLog.fromMap).toList();
  }
}
