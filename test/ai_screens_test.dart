import 'dart:convert';

import 'package:diet_app/data/app_database.dart';
import 'package:diet_app/screens/variety_comparison_screen.dart';
import 'package:diet_app/screens/voice_log_screen.dart';
import 'package:diet_app/services/food_recognition_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

FoodRecognitionService fake(Map<String, Object?> reply) =>
    FoodRecognitionService(client: MockClient((_) async => http.Response(jsonEncode(reply), 200)));

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfiNoIsolate;

  setUp(() async {
    await AppDatabase.instance.close();
    await databaseFactory.deleteDatabase(
        '${await databaseFactory.getDatabasesPath()}/diet_app.db');
    AppDatabase.instance.activeUserId = 1;
    // Open it here, outside the widget test's fake clock.
    await AppDatabase.instance.database;
  });
  tearDown(() => AppDatabase.instance.close());

  testWidgets('variety comparison shows the AI varieties', timeout: const Timeout(Duration(seconds: 60)), (tester) async {
    // A tall screen, so every result is built without scrolling.
    tester.view.physicalSize = const Size(1000, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final service = fake({
      'dish': 'Chicken rice',
      'varieties': [
        {'name': 'Steamed chicken rice', 'db_name': 'Chicken rice', 'calories': 600,
         'protein_g': 25, 'carbs_g': 80, 'fat_g': 20, 'tip': 'Ask for less rice'},
        {'name': 'Roasted chicken rice', 'calories': 650, 'protein_g': 28, 'carbs_g': 75, 'fat_g': 25},
      ],
      'healthiest': 'Steamed chicken rice',
      'summary': 'Steamed is lighter.',
    });
    await tester.pumpWidget(MaterialApp(
        home: VarietyComparisonScreen(service: service, initialDish: 'chicken rice')));
    await tester.runAsync(() async {
      await tester.tap(find.text('Compare with AI'));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    for (var i = 0; i < 10; i++) { await tester.pump(const Duration(milliseconds: 100)); }
    expect(find.text('Steamed is lighter.'), findsOneWidget);
    expect(find.text('Steamed chicken rice'), findsOneWidget);
    expect(find.text('Best everyday pick'), findsOneWidget);
    expect(find.text('Log (AI estimate)'), findsOneWidget);
  });

  testWidgets('typed meal is turned into foods and logged', timeout: const Timeout(Duration(seconds: 60)), (tester) async {
    // A tall screen, so every result is built without scrolling.
    tester.view.physicalSize = const Size(1000, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final service = fake({
      'items': [
        {'name': 'Chicken rice', 'db_name': 'Chicken rice', 'servings': 2},
        {'name': 'Otah', 'servings': 1,
         'estimate': {'serving': '1 piece', 'calories': 60, 'protein_g': 5}},
      ],
      'meal_type': 'dinner',
    });
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => VoiceLogScreen(service: service))),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    for (var i = 0; i < 10; i++) { await tester.pump(const Duration(milliseconds: 100)); }
    await tester.enterText(find.byType(TextField), 'two chicken rice and an otah for dinner');
    await tester.runAsync(() async {
      await tester.tap(find.text('Find foods with AI'));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    for (var i = 0; i < 10; i++) { await tester.pump(const Duration(milliseconds: 100)); }
    expect(find.text('Chicken rice'), findsOneWidget);
    expect(find.text('Otah'), findsOneWidget);
    expect(find.text('Log 2 foods'), findsOneWidget);

    await tester.runAsync(() async {
      await tester.tap(find.text('Log 2 foods'));
      await Future<void>.delayed(const Duration(milliseconds: 800));
    });
    for (var i = 0; i < 10; i++) { await tester.pump(const Duration(milliseconds: 100)); }

    final logs = await tester.runAsync(() => AppDatabase.instance
        .getLogsBetween(DateTime(2000), DateTime(2100)));
    expect(logs!.map((l) => '${l.foodName} x${l.servings} ${l.mealType.name}'),
        unorderedEquals(['Chicken rice x2.0 dinner', 'Otah x1.0 dinner']));
    expect(logs.firstWhere((l) => l.foodName == 'Chicken rice').calories, 1200);
  });
}
