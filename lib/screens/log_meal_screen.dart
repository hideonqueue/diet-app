import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';

import '../data/app_database.dart';
import '../models/account.dart';
import '../models/food_item.dart';
import '../models/meal_log.dart';
import '../services/calorie_calculator.dart';
import '../services/food_recognition_service.dart';
import 'food_comparison_screen.dart';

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
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openLogDialog(FoodItem food) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _LogDialog(food: food),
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
        title: const Text('Log a Meal'),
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

          final foods = snap.data ?? [];

          return ListView(
            padding: const EdgeInsets.only(bottom: 20),
            children: [
              // Camera and Gallery buttons
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _pickImage(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt),
                        label: const Text('Scan Food'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickImage(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library),
                        label: const Text('Gallery'),
                      ),
                    ),
                  ],
                ),
              ),

              // Image preview and AI recognition
              if (_selectedImage != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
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
                          style: const TextStyle(color: Colors.red),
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
                        else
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
                  ),
                ),

              // Compare Foods (US24)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: OutlinedButton.icon(
                  onPressed: _openCompareFoods,
                  icon: const Icon(Icons.compare_arrows),
                  label: const Text('Compare Foods'),
                ),
              ),

              // Food search
              Padding(
                padding: const EdgeInsets.all(12),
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
                  return Column(
                    children: [
                      ListTile(
                        title: Text(food.name),
                        subtitle: Text(
                          '${food.serving} · '
                          'P ${formatGrams(food.proteinG)}'
                          ' · C ${formatGrams(food.carbsG)}'
                          ' · F ${formatGrams(food.fatG)}',
                        ),
                        trailing: Text(
                          '${food.caloriesPerServing.round()} kcal',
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

class _LogDialog extends StatefulWidget {
  const _LogDialog({required this.food});

  final FoodItem food;

  @override
  State<_LogDialog> createState() => _LogDialogState();
}

class _LogDialogState extends State<_LogDialog> {
  double _servings = 1;
  DateTime _date = DateTime.now();
  bool _saving = false;

  late MealType _mealType = _guessMealType();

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
                      ? () => setState(() => _servings -= 0.5)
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
