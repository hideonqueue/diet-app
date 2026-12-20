import 'package:material_ui/material_ui.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../data/app_database.dart';
import '../models/ai_results.dart';
import '../models/food_item.dart';
import '../models/meal_log.dart';
import '../services/calorie_calculator.dart';
import '../services/dietary_checker.dart';
import '../services/food_recognition_service.dart';
import '../services/recommendation_service.dart';
import 'dietary_widgets.dart';

/// One food the AI heard, with the user's choices.
class _Row {
  _Row(this.item) : servings = item.servings;
  final ParsedMealItem item;
  double servings;
  bool selected = true;
}

/// Log food by saying it, e.g. "Two chicken rice and a kopi O for lunch".
/// The phone turns speech into text, then the AI finds the foods and
/// servings. Typing the sentence works too.
class VoiceLogScreen extends StatefulWidget {
  const VoiceLogScreen({super.key, this.service});

  /// Tests pass a fake service.
  final FoodRecognitionService? service;

  @override
  State<VoiceLogScreen> createState() => _VoiceLogScreenState();
}

class _VoiceLogScreenState extends State<VoiceLogScreen> {
  late final FoodRecognitionService _service =
      widget.service ?? FoodRecognitionService();
  final _speech = SpeechToText();
  final _text = TextEditingController();

  bool _speechReady = false;
  bool _speechChecked = false;
  String? _localeId;
  bool _listening = false;

  bool _parsing = false;
  bool _saving = false;
  String? _error;
  List<_Row>? _rows;
  MealType _mealType = RecommendationService.mealFor(DateTime.now());
  DietaryChecker _checker = DietaryChecker(null);

  @override
  void initState() {
    super.initState();
    AppDatabase.instance.getProfile().then((p) {
      if (mounted) setState(() => _checker = DietaryChecker(p));
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _speech.cancel();
    _text.dispose();
    super.dispose();
  }

  Future<bool> _initSpeech() async {
    if (_speechChecked) return _speechReady;
    try {
      _speechReady = await _speech.initialize(
        onError: (e) {
          if (!mounted) return;
          setState(() {
            _listening = false;
            if (e.permanent) {
              _error = e.errorMsg == 'error_no_match' || e.errorMsg == 'error_speech_timeout'
                  ? "Didn't catch that. Tap the microphone and try again."
                  : 'Voice input stopped (${e.errorMsg}). You can type instead.';
            }
          });
        },
        onStatus: (status) {
          if (!mounted) return;
          if (status == SpeechToText.doneStatus || status == SpeechToText.notListeningStatus) {
            setState(() => _listening = false);
          }
        },
      );
      if (_speechReady) {
        // Prefer Singapore English, which knows local food names better.
        final locales = await _speech.locales();
        for (final l in locales) {
          final id = l.localeId.replaceAll('-', '_').toLowerCase();
          if (id == 'en_sg') _localeId = l.localeId;
        }
      }
    } catch (_) {
      _speechReady = false;
    }
    _speechChecked = true;
    return _speechReady;
  }

  Future<void> _toggleListening() async {
    if (_listening) {
      await _speech.stop();
      setState(() => _listening = false);
      return;
    }
    setState(() => _error = null);
    final ready = await _initSpeech();
    if (!mounted) return;
    if (!ready) {
      setState(() => _error =
          "Voice input isn't available on this device, or the microphone "
          'permission was turned off. You can type what you ate instead.');
      return;
    }
    setState(() {
      _listening = true;
      _rows = null;
    });
    await _speech.listen(
      onResult: (r) {
        if (!mounted) return;
        setState(() => _text.text = r.recognizedWords);
        if (r.finalResult && r.recognizedWords.trim().isNotEmpty) _findFoods();
      },
      listenOptions: SpeechListenOptions(
        listenMode: ListenMode.dictation,
        partialResults: true,
        localeId: _localeId,
        pauseFor: const Duration(seconds: 3),
        listenFor: const Duration(seconds: 30),
      ),
    );
  }

  Future<void> _findFoods() async {
    final text = _text.text.trim();
    if (text.length < 2 || _parsing) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _parsing = true;
      _error = null;
      _rows = null;
    });
    try {
      final foods = await AppDatabase.instance.searchFoods('');
      final meal = await _service.parseMeal(text,
          candidates: [for (final f in foods) f.name]);
      if (!mounted) return;
      setState(() {
        _rows = [for (final i in meal.items) _Row(i)];
        if (meal.mealType != null) _mealType = meal.mealType!;
        if (meal.items.isEmpty) {
          _error = "Couldn't find any food in that. Try naming the dishes, "
              'for example "one plate of char kway teow and a teh tarik".';
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _parsing = false);
    }
  }

  List<FoodWarning> _warnings(ParsedMealItem item) {
    final e = item.estimate;
    return _checker.checkNamed(item.name,
        carbsG: e?.carbsG ?? 0, fatG: e?.fatG ?? 0, proteinG: e?.proteinG ?? 0);
  }

  Future<void> _logSelected() async {
    final rows = _rows?.where((r) => r.selected).toList() ?? [];
    if (rows.isEmpty || _saving) return;

    // One alert listing every selected food that clashes.
    final clashes = [
      for (final r in rows)
        for (final w in _warnings(r.item))
          if (w.level == WarningLevel.avoid) FoodWarning(w.level, '${r.item.name}: ${w.reason}'),
    ];
    if (clashes.isNotEmpty) {
      final ok = await confirmFoodWarnings(context, 'Some of these foods', clashes,
          action: 'Log anyway');
      if (!ok || !mounted) return;
    }

    setState(() => _saving = true);
    final db = AppDatabase.instance;
    final now = DateTime.now();
    try {
      for (final r in rows) {
        final dbName = r.item.dbName;
        FoodItem? food = dbName == null ? null : await db.findFoodByName(dbName);
        if (food == null) {
          final estimate = r.item.estimate;
          if (estimate == null) continue;
          food = await db.addFood(estimate.toFood(r.item.name));
        }
        final n = CalorieCalculator.forPortionNutrients(food, r.servings);
        await db.insertMealLog(MealLog(
          foodId: food.id!,
          foodName: food.name,
          servings: r.servings,
          calories: n.calories,
          proteinG: n.proteinG,
          carbsG: n.carbsG,
          fatG: n.fatG,
          mealType: _mealType,
          loggedAt: now,
        ));
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save: $e')));
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Logged ${rows.length} food${rows.length == 1 ? '' : 's'} '
          'for ${_mealType.label.toLowerCase()}'),
    ));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rows = _rows;
    final selected = rows?.where((r) => r.selected).toList() ?? const <_Row>[];

    return Scaffold(
      appBar: AppBar(title: const Text('Log by Voice')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Column(
              children: [
                SizedBox(
                  width: 96,
                  height: 96,
                  child: FloatingActionButton.large(
                    heroTag: 'voice',
                    onPressed: _parsing || _saving ? null : _toggleListening,
                    backgroundColor:
                        _listening ? theme.colorScheme.error : theme.colorScheme.primary,
                    foregroundColor: _listening
                        ? theme.colorScheme.onError
                        : theme.colorScheme.onPrimary,
                    child: Icon(_listening ? Icons.stop : Icons.mic, size: 44),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _listening
                      ? 'Listening... tap to stop'
                      : 'Tap and say what you ate',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'e.g. "Two plates of chicken rice and a kopi O kosong for lunch"',
                  style: theme.textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _text,
            minLines: 2,
            maxLines: 4,
            maxLength: 1000,
            decoration: const InputDecoration(
              labelText: 'What you ate',
              helperText: 'Fix any words the phone misheard, or just type',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _parsing || _listening ? null : _findFoods,
            icon: const Icon(Icons.auto_awesome),
            label: const Text('Find foods with AI'),
          ),
          if (_parsing) ...[
            const SizedBox(height: 16),
            const Center(child: CircularProgressIndicator()),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
          ],
          if (rows != null && rows.isNotEmpty) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Text('Meal', style: theme.textTheme.titleMedium),
                const SizedBox(width: 16),
                Expanded(
                  child: DropdownButton<MealType>(
                    value: _mealType,
                    isExpanded: true,
                    items: [
                      for (final t in MealType.values)
                        DropdownMenuItem(value: t, child: Text(t.label)),
                    ],
                    onChanged: (t) => setState(() => _mealType = t ?? _mealType),
                  ),
                ),
              ],
            ),
            for (final r in rows) _buildRow(r),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: selected.isEmpty || _saving ? null : _logSelected,
              icon: const Icon(Icons.check),
              label: Text('Log ${selected.length} food${selected.length == 1 ? '' : 's'}'),
            ),
            if (selected.any((r) => r.item.dbName == null))
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Foods marked "AI estimate" are not in the food list yet. '
                  'They are added with the AI\'s estimated nutrition.',
                  style: theme.textTheme.bodySmall,
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildRow(_Row r) {
    final warnings = _warnings(r.item);
    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CheckboxListTile(
              contentPadding: const EdgeInsets.only(left: 4),
              controlAffinity: ListTileControlAffinity.leading,
              value: r.selected,
              onChanged: (v) => setState(() => r.selected = v ?? false),
              title: Text(r.item.name),
              subtitle: Text(r.item.dbName != null
                  ? 'From the food list'
                  : 'AI estimate: ${r.item.estimate!.serving}, '
                      '${r.item.estimate!.calories.round()} kcal'),
              secondary: FoodWarningIcon(warnings: warnings),
            ),
            Row(
              children: [
                const SizedBox(width: 16),
                const Text('Servings'),
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: r.servings > 0.5
                      ? () => setState(() =>
                          r.servings = (r.servings - 0.5).clamp(0.5, 20).toDouble())
                      : null,
                ),
                Text(_plain(r.servings)),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: r.servings < 20
                      ? () => setState(() => r.servings += 0.5)
                      : null,
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(left: 16),
              child: FoodWarningText(warnings: warnings),
            ),
          ],
        ),
      ),
    );
  }

  static String _plain(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();
}
