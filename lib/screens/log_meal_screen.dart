import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';

import '../data/app_database.dart';
import '../models/account.dart';
import '../models/food_item.dart';
import '../models/meal_log.dart';
import '../models/user_settings.dart';
import '../services/calorie_calculator.dart';
import '../services/dietary_checker.dart';
import '../services/food_recognition_service.dart';
import '../services/goal_calculator.dart';
import '../services/recommendation_service.dart';
import 'dietary_widgets.dart';
import 'food_comparison_screen.dart';
import 'preferences_screen.dart';
import 'today_plate.dart';
import '../theme/app_theme.dart';
import 'variety_comparison_screen.dart';
import 'voice_log_screen.dart';

class LogMealScreen extends StatefulWidget {
  const LogMealScreen({super.key, required this.user});

  final UserAccount user;

  @override
  State<LogMealScreen> createState() => _LogMealScreenState();
}

class _LogMealScreenState extends State<LogMealScreen> {
  final _searchController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();

  final FoodRecognitionService _foodRecognitionService =
      FoodRecognitionService();

  XFile? _selectedImage;

  // Camera or gallery, so "Retake Photo" opens the same one again.
  ImageSource _lastSource = ImageSource.camera;

  bool _isRecognizing = false;
  String? _recognitionError;
  Map<String, dynamic>? _recognizedFood;

  FoodItem? _matchedFood;

  late Future<List<FoodItem>> _foods =
      AppDatabase.instance.searchFoods('');

  // The user's allergies, diet and conditions, and their settings.
  DietaryChecker _checker = DietaryChecker(null);
  UserSettings _settings = const UserSettings();
  List<Recommendation> _recommendations = const [];
  MealType _recommendedMeal = MealType.lunch;

  // Today so far, for the plate at the top.
  double _goal = CalorieCalculator.defaultDailyGoal;
  double? _proteinTarget;
  bool _personalGoal = false;
  Map<MealType, double> _todayByMeal = const {};
  Nutrients _todayTotals = const Nutrients();

  @override
  void initState() {
    super.initState();
    _loadPersonalData();
    AppDatabase.instance.changes.addListener(_loadPersonalData);
  }

  /// Reloads the profile, settings and recommendations. Runs again whenever
  /// a meal, the profile or the settings change.
  Future<void> _loadPersonalData() async {
    final db = AppDatabase.instance;
    try {
      final profile = await db.getProfile();
      final settings = await db.getSettings();
      final checker = DietaryChecker(profile);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final recentLogs = await db.getLogsBetween(
          today.subtract(const Duration(days: 3)),
          today.add(const Duration(days: 1)));
      final eatenToday = recentLogs
          .where((l) => !l.loggedAt.isBefore(today))
          .fold<double>(0, (sum, l) => sum + l.calories);
      final plan = profile == null ? null : GoalCalculator.calculate(profile);
      final goal = plan?.calorieGoal ?? CalorieCalculator.defaultDailyGoal;
      final todayLogs = recentLogs.where((l) => !l.loggedAt.isBefore(today));
      final byMeal = <MealType, double>{};
      var protein = 0.0, carbs = 0.0, fat = 0.0;
      for (final l in todayLogs) {
        byMeal[l.mealType] = (byMeal[l.mealType] ?? 0) + l.calories;
        protein += l.proteinG;
        carbs += l.carbsG;
        fat += l.fatG;
      }
      final meal = RecommendationService.mealFor(now);
      final recommendations = settings.showRecommendations
          ? RecommendationService.recommend(
              foods: await db.searchFoods(''),
              checker: checker,
              settings: settings,
              remainingCalories: goal - eatenToday,
              meal: meal,
              recentFoodNames: {for (final l in recentLogs) l.foodName},
            )
          : const <Recommendation>[];
      if (!mounted) return;
      setState(() {
        _checker = checker;
        _settings = settings;
        _recommendations = recommendations;
        _recommendedMeal = meal;
        _goal = goal;
        _proteinTarget = plan?.proteinTargetG;
        _personalGoal = plan != null;
        _todayByMeal = byMeal;
        _todayTotals = Nutrients(
            calories: eatenToday, proteinG: protein, carbsG: carbs, fatG: fat);
      });
    } catch (e) {
      debugPrint('Could not load profile for recommendations: $e');
    }
  }

  Future<void> _hideRecommendation(FoodItem food) async {
    await AppDatabase.instance.saveSettings(
        _settings.copyWith(hiddenFoods: {..._settings.hiddenFoods, food.name}));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text("${food.name} won't be suggested again"),
      action: SnackBarAction(
        label: 'Undo',
        onPressed: () => AppDatabase.instance.saveSettings(_settings.copyWith(
            hiddenFoods: {..._settings.hiddenFoods}..remove(food.name))),
      ),
    ));
  }

  void _openPreferences() => Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PreferencesScreen()));

  void _openVoiceLog() => Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const VoiceLogScreen()));

  void _openVarietyComparison() => Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const VarietyComparisonScreen()));

  // The AI's confidence (0 to 1) as a whole percentage. Copes with the value
  // arriving as text or missing, instead of crashing the screen.
  static int _confidencePercent(Object? value) {
    final n = value is num ? value.toDouble() : double.tryParse('$value');
    if (n == null || !n.isFinite) return 0;
    return (n.clamp(0, 1) * 100).round();
  }

  // Normalise food names before comparing them.
  String _normaliseFoodName(String name) {
    return name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9 ]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  // Match Gemini's food name against the existing SQLite database.
  Future<FoodItem?> _findMatchingFood(String recognisedName) async {
    final query = _normaliseFoodName(recognisedName);

    if (query.isEmpty || query == 'unknown') {
      return null;
    }

    final foods = await AppDatabase.instance.searchFoods('');

    // First, look for an exact match.
    for (final food in foods) {
      final databaseName = _normaliseFoodName(food.name);

      if (databaseName == query) {
        return food;
      }
    }

    // Next, look for names containing one another.
    final matches = foods.where((food) {
      final databaseName = _normaliseFoodName(food.name);

      return databaseName.isNotEmpty &&
          (query.contains(databaseName) ||
              databaseName.contains(query));
    }).toList();

    if (matches.isEmpty) {
      return null;
    }

    // Prefer the most specific matching food name.
    matches.sort(
      (a, b) => b.name.length.compareTo(a.name.length),
    );

    return matches.first;
  }

  Future<void> _pickImage(ImageSource source) async {
    final XFile? image = await _imagePicker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1600,
    );

    if (image == null || !mounted) return;

    setState(() {
      _lastSource = source;
      _selectedImage = image;
      _recognizedFood = null;
      _matchedFood = null;
      _recognitionError = null;
    });
  }

  Future<void> _recognizeFood() async {
    if (_selectedImage == null || _isRecognizing) return;

    setState(() {
      _isRecognizing = true;
      _recognitionError = null;
      _recognizedFood = null;
      _matchedFood = null;
    });

    try {
      final result = await _foodRecognitionService.recognizeFood(
        File(_selectedImage!.path),
      );

      final foodName = result['food_name']?.toString() ?? '';

      final matchedFood = await _findMatchingFood(foodName);

      if (!mounted) return;

      setState(() {
        _recognizedFood = result;
        _matchedFood = matchedFood;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _recognitionError = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isRecognizing = false;
        });
      }
    }
  }

  @override
  void dispose() {
    AppDatabase.instance.changes.removeListener(_loadPersonalData);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openLogDialog(FoodItem food) async {
    final ok = await confirmFoodWarnings(
        context, food.name, _checker.check(food), action: 'Log anyway');
    if (!ok || !mounted) return;

    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => LogFoodDialog(food: food),
    );

    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${food.name} logged')),
      );
    }
  }

  // US24: Compare Foods is for Premium Users only.
  void _openCompareFoods() {
    if (!widget.user.hasPremiumAccess) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Compare Foods is a Premium feature')),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const FoodComparisonScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Today'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: Center(
              child: Text(
                DateFormat('EEE d MMM').format(DateTime.now()),
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            ),
          ),
        ],
      ),
      body: FutureBuilder<List<FoodItem>>(
        future: _foods,
        builder: (context, snap) {
          // Only show the spinner on the very first load. While a new search
          // runs, keep showing the previous results, so the search box (and
          // the keyboard) stays on screen as you type.
          if (!snap.hasData && !snap.hasError) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          // Foods to avoid are hidden, or shown with a warning.
          final foods = [
            for (final food in snap.data ?? <FoodItem>[])
              if (!_settings.hideAvoidFoods || !_checker.shouldAvoid(food)) food,
          ];
          final hiddenCount = (snap.data?.length ?? 0) - foods.length;

          return ListView(
            padding: const EdgeInsets.only(bottom: 20),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: TodayPlate(
                  goal: _goal,
                  byMeal: _todayByMeal,
                  proteinG: _todayTotals.proteinG,
                  carbsG: _todayTotals.carbsG,
                  fatG: _todayTotals.fatG,
                  proteinTargetG: _proteinTarget,
                  isPersonalGoal: _personalGoal,
                ),
              ),

              // Three ways to log: photo, gallery, voice.
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Row(
                  children: [
                    Expanded(
                      flex: 5,
                      child: FilledButton.icon(
                        onPressed: () => _pickImage(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_outlined),
                        label: const Text('Scan food'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 4,
                      child: OutlinedButton.icon(
                        onPressed: _openVoiceLog,
                        icon: const Icon(Icons.mic_none),
                        label: const Text('Say it'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.outlined(
                      tooltip: 'Choose a photo',
                      onPressed: () => _pickImage(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined),
                      style: IconButton.styleFrom(
                        minimumSize: const Size(50, 50),
                        backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
                        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant, width: 1.2),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ],
                ),
              ),

              if (_settings.showRecommendations && _recommendations.isNotEmpty)
                _RecommendationsCard(
                  meal: _recommendedMeal,
                  recommendations: _recommendations,
                  onLog: _openLogDialog,
                  onHide: _hideRecommendation,
                  onCustomise: _openPreferences,
                ),

              // Image preview and AI recognition
              if (_selectedImage != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(
                          File(_selectedImage!.path),
                          height: 180,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),

                      TextButton.icon(
                        onPressed: _isRecognizing
                            ? null
                            : () => _pickImage(_lastSource),
                        icon: const Icon(Icons.refresh),
                        label: Text(_lastSource == ImageSource.camera
                            ? 'Retake Photo'
                            : 'Choose Another Photo'),
                      ),

                      FilledButton.icon(
                        onPressed:
                            _isRecognizing ? null : _recognizeFood,
                        icon: const Icon(Icons.auto_awesome),
                        label: const Text('Recognize Food with AI'),
                      ),

                      // Loading indicator
                      if (_isRecognizing) ...[
                        const SizedBox(height: 12),
                        const Center(
                          child: CircularProgressIndicator(),
                        ),
                        const SizedBox(height: 8),
                        const Center(
                          child: Text('Identifying your food...'),
                        ),
                      ],

                      // Recognition error
                      if (_recognitionError != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _recognitionError!,
                          style: const TextStyle(color: AppColors.chilli),
                        ),
                      ],

                      // AI recognition result
                      if (_recognizedFood != null) ...[
                        const SizedBox(height: 12),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'AI Recognition Result',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Food: ${_recognizedFood!['food_name']}',
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Description: '
                                  '${_recognizedFood!['description']}',
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Confidence: '
                                  '${_confidencePercent(_recognizedFood!['confidence'])}%',
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Matched database food
                        const SizedBox(height: 8),

                        if (_matchedFood != null)
                          Card(
                            color: Theme.of(context)
                                .colorScheme
                                .primaryContainer,
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  const Row(
                                    children: [
                                      Icon(Icons.check_circle),
                                      SizedBox(width: 8),
                                      Text(
                                        'Matching Food Found',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    _matchedFood!.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Serving: ${_matchedFood!.serving}',
                                  ),
                                  Text(
                                    'Calories: '
                                    '${_matchedFood!.caloriesPerServing.round()} kcal',
                                  ),
                                  Text(
                                    'Protein: '
                                    '${formatGrams(_matchedFood!.proteinG)}',
                                  ),
                                  Text(
                                    'Carbs: '
                                    '${formatGrams(_matchedFood!.carbsG)}',
                                  ),
                                  Text(
                                    'Fat: '
                                    '${formatGrams(_matchedFood!.fatG)}',
                                  ),
                                  FoodWarningBox(
                                      warnings: _checker.check(_matchedFood!)),
                                  const SizedBox(height: 12),
                                  SizedBox(
                                    width: double.infinity,
                                    child: FilledButton.icon(
                                      onPressed: () =>
                                          _openLogDialog(_matchedFood!),
                                      icon: const Icon(Icons.add),
                                      label: const Text('Log This Food'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else ...[
                          FoodWarningBox(
                            warnings: _checker.checkNamed(
                                '${_recognizedFood!['food_name'] ?? ''}'),
                          ),
                          Card(
                            child: const Padding(
                              padding: EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(Icons.info_outline),
                                      SizedBox(width: 8),
                                      Text(
                                        'No Matching Food Found',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    'This food was not found in your '
                                    'database. Try searching for it '
                                    'manually below.',
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),

              // Compare Foods (US24) and AI variety comparison
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _openCompareFoods,
                        icon: const Icon(Icons.compare_arrows),
                        label: const Text('Compare'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _openVarietyComparison,
                        icon: const Icon(Icons.auto_awesome),
                        label: const Text('Varieties'),
                      ),
                    ),
                  ],
                ),
              ),

              // Food search
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: TextField(
                  controller: _searchController,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Search Singapore foods',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (text) {
                    setState(() {
                      _foods =
                          AppDatabase.instance.searchFoods(text);
                    });
                  },
                ),
              ),

              if (hiddenCount > 0)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    '$hiddenCount food${hiddenCount == 1 ? '' : 's'} hidden '
                    'because of your allergies or diet.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),

              // Food database
              if (foods.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(
                    child: Text('No foods found'),
                  ),
                )
              else
                ...foods.map((food) {
                  final warnings = _checker.check(food);
                  return Column(
                    children: [
                      ListTile(
                        title: Text(food.name),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${food.serving} · '
                              'P ${formatGrams(food.proteinG)}'
                              ' · C ${formatGrams(food.carbsG)}'
                              ' · F ${formatGrams(food.fatG)}',
                            ),
                            FoodWarningText(warnings: warnings),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FoodWarningIcon(warnings: warnings),
                            const SizedBox(width: 6),
                            Text(
                              '${food.caloriesPerServing.round()}',
                              style: AppFonts.heading(18, weight: 700),
                            ),
                            Text(' kcal',
                                style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                        onTap: () => _openLogDialog(food),
                      ),
                      const Divider(height: 1),
                    ],
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}

/// "Recommended for lunch": foods that suit the user's restrictions,
/// remaining calories and recommendation settings.
class _RecommendationsCard extends StatelessWidget {
  const _RecommendationsCard({
    required this.meal,
    required this.recommendations,
    required this.onLog,
    required this.onHide,
    required this.onCustomise,
  });

  final MealType meal;
  final List<Recommendation> recommendations;
  final ValueChanged<FoodItem> onLog;
  final ValueChanged<FoodItem> onHide;
  final VoidCallback onCustomise;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 16, right: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Recommended for ${meal.label.toLowerCase()}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: onCustomise,
                    icon: const Icon(Icons.tune, size: 18),
                    label: const Text('Customise'),
                  ),
                ],
              ),
            ),
            for (final r in recommendations)
              ListTile(
                dense: true,
                title: Text(r.food.name),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.reason),
                    FoodWarningText(warnings: r.warnings),
                  ],
                ),
                onTap: () => onLog(r.food),
                trailing: IconButton(
                  tooltip: 'Not for me',
                  icon: const Icon(Icons.thumb_down_alt_outlined, size: 20),
                  onPressed: () => onHide(r.food),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Asks for servings, meal and date, then logs [food]. Pops true when saved.
class LogFoodDialog extends StatefulWidget {
  const LogFoodDialog({
    super.key,
    required this.food,
    this.initialServings = 1,
    this.initialMealType,
  });

  final FoodItem food;
  final double initialServings;
  final MealType? initialMealType;

  @override
  State<LogFoodDialog> createState() => _LogFoodDialogState();
}

class _LogFoodDialogState extends State<LogFoodDialog> {
  late double _servings = widget.initialServings;
  DateTime _date = DateTime.now();
  bool _saving = false;

  late MealType _mealType = widget.initialMealType ?? _guessMealType();

  MealType _guessMealType() {
    final hour = DateTime.now().hour;

    if (hour < 11) return MealType.breakfast;
    if (hour < 16) return MealType.lunch;
    if (hour < 21) return MealType.dinner;

    return MealType.snack;
  }

  Nutrients get _nutrients =>
      CalorieCalculator.forPortionNutrients(widget.food, _servings);

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  Future<void> _save() async {
    // A quick double tap would otherwise log the meal twice.
    if (_saving) return;
    setState(() => _saving = true);

    final now = DateTime.now();
    final n = _nutrients;

    final log = MealLog(
      foodId: widget.food.id!,
      foodName: widget.food.name,
      servings: _servings,
      calories: n.calories,
      proteinG: n.proteinG,
      carbsG: n.carbsG,
      fatG: n.fatG,
      mealType: _mealType,
      loggedAt: DateTime(
        _date.year,
        _date.month,
        _date.day,
        now.hour,
        now.minute,
      ),
    );

    try {
      await AppDatabase.instance.insertMealLog(log);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save this meal: $e')),
      );
      return;
    }

    if (!mounted) return;

    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final food = widget.food;
    final n = _nutrients;

    return AlertDialog(
      title: Text(food.name),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '1 serving = ${food.serving} '
              '(${food.caloriesPerServing.round()} kcal)',
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                const Text('Servings'),
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: _servings > 0.5
                      ? () => setState(() => _servings =
                          (_servings - 0.5).clamp(0.5, double.infinity))
                      : null,
                ),
                Text(_servings.toString()),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () => setState(() => _servings += 0.5),
                ),
              ],
            ),

            DropdownButton<MealType>(
              value: _mealType,
              isExpanded: true,
              items: [
                for (final t in MealType.values)
                  DropdownMenuItem(
                    value: t,
                    child: Text(t.label),
                  ),
              ],
              onChanged: (t) => setState(
                () => _mealType = t ?? _mealType,
              ),
            ),

            TextButton.icon(
              icon: const Icon(Icons.calendar_today, size: 18),
              label: Text(
                DateFormat('EEE, d MMM yyyy').format(_date),
              ),
              onPressed: _pickDate,
            ),

            const SizedBox(height: 8),

            Text(
              'Total: ${n.calories.round()} kcal',
              style: Theme.of(context).textTheme.titleMedium,
            ),

            Text(
              'Protein ${formatGrams(n.proteinG)} · '
              'Carbs ${formatGrams(n.carbsG)} · '
              'Fat ${formatGrams(n.fatG)}',
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}

/// Alerts about allergies or diet if needed, then opens [LogFoodDialog].
/// Returns true when the meal was logged.
Future<bool> logFoodWithChecks(
  BuildContext context,
  FoodItem food,
  DietaryChecker checker, {
  double initialServings = 1,
  MealType? initialMealType,
}) async {
  final ok = await confirmFoodWarnings(context, food.name, checker.check(food),
      action: 'Log anyway');
  if (!ok || !context.mounted) return false;
  final saved = await showDialog<bool>(
    context: context,
    builder: (_) => LogFoodDialog(
      food: food,
      initialServings: initialServings,
      initialMealType: initialMealType,
    ),
  );
  if (saved == true && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${food.name} logged')),
    );
  }
  return saved == true;
}
