import 'package:material_ui/material_ui.dart';

import '../data/app_database.dart';
import '../models/ai_results.dart';
import '../models/food_item.dart';
import '../services/calorie_calculator.dart';
import '../services/dietary_checker.dart';
import '../services/food_recognition_service.dart';
import 'dietary_widgets.dart';
import 'log_meal_screen.dart';

enum _SortBy { calories, protein, sugar, salt }

/// Compares the common Singapore varieties of a dish with AI, for example
/// steamed vs roasted vs soy sauce chicken rice, or white vs black carrot cake.
class VarietyComparisonScreen extends StatefulWidget {
  const VarietyComparisonScreen({super.key, this.service, this.initialDish});

  /// Tests pass a fake service.
  final FoodRecognitionService? service;
  final String? initialDish;

  @override
  State<VarietyComparisonScreen> createState() => _VarietyComparisonScreenState();
}

class _VarietyComparisonScreenState extends State<VarietyComparisonScreen> {
  late final FoodRecognitionService _service =
      widget.service ?? FoodRecognitionService();
  late final _dish = TextEditingController(text: widget.initialDish ?? '');

  DietaryChecker _checker = DietaryChecker(null);
  bool _loading = false;
  String? _error;
  VarietyComparison? _result;
  _SortBy _sortBy = _SortBy.calories;

  static const _examples = [
    'Chicken rice',
    'Carrot cake',
    'Roti prata',
    'Kopi',
    'Fishball noodles',
    'Nasi lemak',
    'Yong tau foo',
    'Bubble tea',
  ];

  @override
  void initState() {
    super.initState();
    AppDatabase.instance.getProfile().then((p) {
      if (mounted) setState(() => _checker = DietaryChecker(p));
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _dish.dispose();
    super.dispose();
  }

  Future<void> _compare() async {
    final dish = _dish.text.trim();
    if (dish.length < 2 || _loading) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
      _result = null;
    });
    try {
      final foods = await AppDatabase.instance.searchFoods('');
      final result = await _service.compareVarieties(
        dish,
        candidates: [for (final f in foods) f.name],
        allergens: _checker.avoidListForAi,
        diet: _checker.dietForAi,
        conditions: _checker.conditionsForAi,
      );
      if (!mounted) return;
      setState(() {
        _result = result;
        if (result.varieties.isEmpty) {
          _error = "Couldn't find varieties for \"$dish\". Try another dish name.";
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<DishVariety> _sorted(List<DishVariety> list) {
    double key(DishVariety v) => switch (_sortBy) {
          _SortBy.calories => v.estimate.calories,
          _SortBy.protein => -v.estimate.proteinG,
          _SortBy.sugar => v.estimate.sugarG,
          _SortBy.salt => v.estimate.sodiumMg,
        };
    return [...list]..sort((a, b) => key(a).compareTo(key(b)));
  }

  Future<void> _log(DishVariety v) async {
    final db = AppDatabase.instance;
    final dbName = v.dbName;
    FoodItem? food = dbName == null ? null : await db.findFoodByName(dbName);
    // Not in the app yet: save the AI estimate as a food so it can be logged.
    food ??= await db.addFood(v.estimate.toFood(v.name));
    if (!mounted) return;
    await logFoodWithChecks(context, food, _checker);
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    final maxKcal = result == null || result.varieties.isEmpty
        ? 1.0
        : result.varieties
            .map((v) => v.estimate.calories)
            .reduce((a, b) => a > b ? a : b);

    return Scaffold(
      appBar: AppBar(title: const Text('Compare Varieties')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Many hawker dishes come in several versions. Type a dish and AI '
            'compares its common Singapore varieties.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _dish,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _compare(),
            decoration: InputDecoration(
              labelText: 'Dish',
              hintText: 'e.g. chicken rice',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: 'Compare',
                icon: const Icon(Icons.search),
                onPressed: _loading ? null : _compare,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 0,
            children: [
              for (final e in _examples)
                ActionChip(
                  label: Text(e),
                  onPressed: _loading
                      ? null
                      : () {
                          _dish.text = e;
                          _compare();
                        },
                ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _loading ? null : _compare,
            icon: const Icon(Icons.auto_awesome),
            label: const Text('Compare with AI'),
          ),
          if (_loading) ...[
            const SizedBox(height: 24),
            const Center(child: CircularProgressIndicator()),
            const SizedBox(height: 8),
            const Center(child: Text('Comparing varieties...')),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          if (result != null && result.varieties.isNotEmpty) ...[
            const SizedBox(height: 16),
            if (result.summary.isNotEmpty)
              Card(
                color: Theme.of(context).colorScheme.secondaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(result.dish,
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 6),
                      Text(result.summary),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Text('Sort by '),
                const SizedBox(width: 4),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final s in _SortBy.values)
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text(switch (s) {
                                _SortBy.calories => 'Fewest kcal',
                                _SortBy.protein => 'Most protein',
                                _SortBy.sugar => 'Least sugar',
                                _SortBy.salt => 'Least salt',
                              }),
                              selected: _sortBy == s,
                              onSelected: (_) => setState(() => _sortBy = s),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            for (final v in _sorted(result.varieties))
              _VarietyCard(
                variety: v,
                isHealthiest: v.name == result.healthiest,
                maxCalories: maxKcal,
                warnings: _checker.checkNamed(
                  v.dbName ?? v.name,
                  carbsG: v.estimate.carbsG,
                  fatG: v.estimate.fatG,
                  proteinG: v.estimate.proteinG,
                ),
                onLog: () => _log(v),
              ),
            const SizedBox(height: 8),
            Text(
              'AI estimates for a typical serving. Real portions and recipes vary '
              'between stalls.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}

class _VarietyCard extends StatelessWidget {
  const _VarietyCard({
    required this.variety,
    required this.isHealthiest,
    required this.maxCalories,
    required this.warnings,
    required this.onLog,
  });

  final DishVariety variety;
  final bool isHealthiest;
  final double maxCalories;
  final List<FoodWarning> warnings;
  final VoidCallback onLog;

  @override
  Widget build(BuildContext context) {
    final e = variety.estimate;
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(top: 10),
      shape: isHealthiest
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: theme.colorScheme.primary, width: 2),
            )
          : null,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(variety.name, style: theme.textTheme.titleMedium),
                ),
                if (isHealthiest)
                  Chip(
                    avatar: const Icon(Icons.eco, size: 16),
                    label: const Text('Best everyday pick'),
                    visualDensity: VisualDensity.compact,
                    backgroundColor: theme.colorScheme.primaryContainer,
                  ),
              ],
            ),
            if (variety.description.isNotEmpty)
              Text(variety.description, style: theme.textTheme.bodySmall),
            const SizedBox(height: 8),
            Row(
              children: [
                SizedBox(
                  width: 80,
                  child: Text('${e.calories.round()} kcal',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: maxCalories > 0 ? e.calories / maxCalories : 0,
                      minHeight: 8,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${e.serving} · Protein ${formatGrams(e.proteinG)} · '
              'Carbs ${formatGrams(e.carbsG)} · Fat ${formatGrams(e.fatG)}'
              '${e.sugarG > 0 ? ' · Sugar ${formatGrams(e.sugarG)}' : ''}'
              '${e.sodiumMg > 0 ? ' · Sodium ${e.sodiumMg.round()} mg' : ''}',
            ),
            if (variety.watchOut != null) ...[
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline, size: 18),
                  const SizedBox(width: 6),
                  Expanded(child: Text(variety.watchOut!)),
                ],
              ),
            ],
            FoodWarningBox(warnings: warnings),
            if (variety.tip.isNotEmpty) ...[
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.lightbulb_outline, size: 18),
                  const SizedBox(width: 6),
                  Expanded(child: Text(variety.tip)),
                ],
              ),
            ],
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onLog,
                icon: const Icon(Icons.add),
                label: Text(variety.dbName == null ? 'Log (AI estimate)' : 'Log this'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
