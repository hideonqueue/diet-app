import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/food_item.dart';
import '../models/meal_log.dart';

/// Single access point to the local SQLite database.
class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  /// Version 1: calories only. Version 2: adds protein, carbs and fat.
  static const int _dbVersion = 2;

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

    final batch = db.batch();
    for (final food in _seedFoods) {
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
      for (final food in _seedFoods) {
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

  // PLACEHOLDER values per serving (approximate, for development only).
  // Calories, protein, carbs and fat in grams. Replace with verified figures
  // from your dataset (e.g. HPB's Energy & Nutrient Composition of Foods
  // database) before the final demo.
  static const List<Map<String, Object>> _seedFoods = [
    {'name': 'Chicken rice', 'category': 'Rice', 'serving': '1 plate', 'calories': 600.0, 'protein': 25.0, 'carbs': 80.0, 'fat': 20.0},
    {'name': 'Nasi lemak', 'category': 'Rice', 'serving': '1 plate', 'calories': 650.0, 'protein': 18.0, 'carbs': 84.0, 'fat': 27.0},
    {'name': 'Laksa', 'category': 'Noodles', 'serving': '1 bowl', 'calories': 590.0, 'protein': 21.0, 'carbs': 61.0, 'fat': 29.0},
    {'name': 'Char kway teow', 'category': 'Noodles', 'serving': '1 plate', 'calories': 740.0, 'protein': 20.0, 'carbs': 88.0, 'fat': 34.0},
    {'name': 'Bak chor mee', 'category': 'Noodles', 'serving': '1 bowl', 'calories': 500.0, 'protein': 24.0, 'carbs': 62.0, 'fat': 17.0},
    {'name': 'Wanton noodles', 'category': 'Noodles', 'serving': '1 plate', 'calories': 410.0, 'protein': 18.0, 'carbs': 58.0, 'fat': 12.0},
    {'name': 'Mee goreng', 'category': 'Noodles', 'serving': '1 plate', 'calories': 660.0, 'protein': 22.0, 'carbs': 88.0, 'fat': 24.0},
    {'name': 'Roti prata (plain)', 'category': 'Bread', 'serving': '1 piece', 'calories': 200.0, 'protein': 4.0, 'carbs': 28.0, 'fat': 8.0},
    {'name': 'Kaya toast', 'category': 'Bread', 'serving': '2 slices', 'calories': 300.0, 'protein': 7.0, 'carbs': 43.0, 'fat': 11.0},
    {'name': 'Soft-boiled egg', 'category': 'Egg', 'serving': '1 egg', 'calories': 70.0, 'protein': 6.0, 'carbs': 0.5, 'fat': 5.0},
    {'name': 'Teh tarik', 'category': 'Drinks', 'serving': '1 cup', 'calories': 120.0, 'protein': 3.0, 'carbs': 18.0, 'fat': 4.0},
    {'name': 'Kopi (with milk and sugar)', 'category': 'Drinks', 'serving': '1 cup', 'calories': 100.0, 'protein': 2.0, 'carbs': 15.0, 'fat': 3.5},
  ];
}
