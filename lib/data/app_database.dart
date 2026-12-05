import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/food_item.dart';
import '../models/meal_log.dart';

/// Single access point to the local SQLite database.
class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  /// Bumps every time meal logs change, so screens (e.g. reports) can refresh.
  final ValueNotifier<int> changes = ValueNotifier<int>(0);

  Database? _db;
  Future<Database> get _database async => _db ??= await _open();

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'diet_app.db');
    return openDatabase(path, version: 1, onCreate: _onCreate);
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE foods(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        serving TEXT NOT NULL,
        calories REAL NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE meal_logs(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        food_id INTEGER NOT NULL,
        food_name TEXT NOT NULL,
        servings REAL NOT NULL,
        calories REAL NOT NULL,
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

  // PLACEHOLDER calorie values (approximate, for development only).
  // Replace with verified figures from your dataset (e.g. HPB's Energy &
  // Nutrient Composition of Foods database) before the final demo.
  static const List<Map<String, Object>> _seedFoods = [
    {'name': 'Chicken rice', 'category': 'Rice', 'serving': '1 plate', 'calories': 600.0},
    {'name': 'Nasi lemak', 'category': 'Rice', 'serving': '1 plate', 'calories': 650.0},
    {'name': 'Laksa', 'category': 'Noodles', 'serving': '1 bowl', 'calories': 590.0},
    {'name': 'Char kway teow', 'category': 'Noodles', 'serving': '1 plate', 'calories': 740.0},
    {'name': 'Bak chor mee', 'category': 'Noodles', 'serving': '1 bowl', 'calories': 500.0},
    {'name': 'Wanton noodles', 'category': 'Noodles', 'serving': '1 plate', 'calories': 410.0},
    {'name': 'Mee goreng', 'category': 'Noodles', 'serving': '1 plate', 'calories': 660.0},
    {'name': 'Roti prata (plain)', 'category': 'Bread', 'serving': '1 piece', 'calories': 200.0},
    {'name': 'Kaya toast', 'category': 'Bread', 'serving': '2 slices', 'calories': 300.0},
    {'name': 'Soft-boiled egg', 'category': 'Egg', 'serving': '1 egg', 'calories': 70.0},
    {'name': 'Teh tarik', 'category': 'Drinks', 'serving': '1 cup', 'calories': 120.0},
    {'name': 'Kopi (with milk and sugar)', 'category': 'Drinks', 'serving': '1 cup', 'calories': 100.0},
  ];
}
