import 'package:material_ui/material_ui.dart';

import '../data/app_database.dart';
import '../models/food_comparison.dart';
import '../models/food_item.dart';
import '../services/calorie_calculator.dart';
import '../services/food_service.dart';

/// US24 - Compare Food Nutritional Values (Premium Users only).
/// LogMealScreen checks premium access before opening this page.
class FoodComparisonScreen extends StatefulWidget {
  const FoodComparisonScreen({super.key});

  @override
  State<FoodComparisonScreen> createState() => _FoodComparisonScreenState();
}

class _FoodComparisonScreenState extends State<FoodComparisonScreen> {
  final FoodService _service = FoodService(AppDatabase.instance);

  FoodItem? _food1;
  FoodItem? _food2;
  double _servings1 = 1;
  double _servings2 = 1;

  FoodComparison? _comparison;
  String? _message;
  bool _comparing = false;

  /// Applies a change to the form and clears the old result, so the table
  /// never shows values for a different food or serving size.
  void _change(VoidCallback update) {
    setState(() {
      update();
      _comparison = null;
      _message = null;
    });
  }

  Future<void> _compareFoods() async {
    final food1 = _food1;
    final food2 = _food2;

    // Activity diagram: "Two foods selected?" -> No
    if (food1 == null || food2 == null) {
      setState(() {
        _comparison = null;
        _message = 'Select two food items before comparing';
      });
      return;
    }

    setState(() {
      _comparing = true;
      _comparison = null;
      _message = null;
    });

    FoodComparison? comparison;
    String? message;
    try {
      comparison = await _service.compareFoods(
        food1.id!,
        food2.id!,
        _servings1,
        _servings2,
      );
    } on FoodNotFoundException catch (e) {
      // Activity diagram: "Both foods found?" -> No
      message = e.toString();
    } catch (_) {
      message = 'Could not compare these foods. Please try again.';
    }

    if (!mounted) return;
    setState(() {
      _comparing = false;
      _comparison = comparison;
      _message = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Compare Foods')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Locked while comparing, so the result always matches the form.
            AbsorbPointer(
              absorbing: _comparing,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _FoodPicker(
                    label: 'First food',
                    service: _service,
                    selected: _food1,
                    servings: _servings1,
                    onSelected: (food) => _change(() {
                      _food1 = food;
                      _servings1 = 1;
                    }),
                    onServingsChanged: (s) => _change(() => _servings1 = s),
                  ),
                  const SizedBox(height: 12),
                  _FoodPicker(
                    label: 'Second food',
                    service: _service,
                    selected: _food2,
                    servings: _servings2,
                    onSelected: (food) => _change(() {
                      _food2 = food;
                      _servings2 = 1;
                    }),
                    onServingsChanged: (s) => _change(() => _servings2 = s),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _comparing ? null : _compareFoods,
              child: const Text('Compare'),
            ),
            if (_comparing) ...[
              const SizedBox(height: 16),
              const Center(child: CircularProgressIndicator()),
            ],
            if (_message != null) ...[
              const SizedBox(height: 12),
              Text(
                _message!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            if (_comparison != null) ...[
              const SizedBox(height: 16),
              _ComparisonCard(comparison: _comparison!),
            ],
          ],
        ),
      ),
    );
  }
}

/// Search box and results, or the chosen food with its serving size.
class _FoodPicker extends StatefulWidget {
  const _FoodPicker({
    required this.label,
    required this.service,
    required this.selected,
    required this.servings,
    required this.onSelected,
    required this.onServingsChanged,
  });

  final String label;
  final FoodService service;
  final FoodItem? selected;
  final double servings;

  /// Called with the chosen food, or null when the user wants to change it.
  final ValueChanged<FoodItem?> onSelected;
  final ValueChanged<double> onServingsChanged;

  @override
  State<_FoodPicker> createState() => _FoodPickerState();
}

class _FoodPickerState extends State<_FoodPicker> {
  final _searchController = TextEditingController();
  List<FoodItem>? _results; // null = nothing searched yet
  String? _error;
  int _searchId = 0;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _search(String query) async {
    // Ignore a slow search that finishes after a newer one has started.
    final id = ++_searchId;
    if (query.trim().isEmpty) {
      setState(() {
        _results = null;
        _error = null;
      });
      return;
    }

    List<FoodItem>? results;
    String? error;
    try {
      results = await widget.service.searchFood(query);
    } catch (_) {
      error = 'Could not search foods. Please try again.';
    }

    if (!mounted || id != _searchId) return;
    setState(() {
      _results = results;
      _error = error;
    });
  }

  void _select(FoodItem food) {
    _searchId++;
    _searchController.clear();
    _results = null;
    FocusScope.of(context).unfocus();
    widget.onSelected(food);
  }

  @override
  Widget build(BuildContext context) {
    final food = widget.selected;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.label, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (food == null) ..._buildSearch() else ..._buildSelected(food),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildSearch() {
    final results = _results;
    return [
      TextField(
        controller: _searchController,
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.search),
          hintText: 'Search Singapore foods',
          border: OutlineInputBorder(),
        ),
        onChanged: _search,
      ),
      if (_error != null)
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(_error!),
        )
      else if (results != null && results.isEmpty)
        const Padding(
          padding: EdgeInsets.all(12),
          child: Text('No foods found'),
        )
      else if (results != null)
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 240),
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: results.length,
            itemBuilder: (context, i) => ListTile(
              title: Text(results[i].name),
              subtitle: Text(results[i].serving),
              trailing: Text('${results[i].caloriesPerServing.round()} kcal'),
              onTap: () => _select(results[i]),
            ),
          ),
        ),
    ];
  }

  List<Widget> _buildSelected(FoodItem food) {
    final servings = widget.servings;
    return [
      Row(
        children: [
          Expanded(
            child: Text(
              food.name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          TextButton(
            onPressed: () => widget.onSelected(null),
            child: const Text('Change'),
          ),
        ],
      ),
      Text('1 serving = ${food.serving}'),
      Row(
        children: [
          const Text('Servings'),
          IconButton(
            icon: const Icon(Icons.remove_circle_outline),
            onPressed: servings > 0.5
                ? () => widget.onServingsChanged(servings - 0.5)
                : null,
          ),
          Text(servings.toString()),
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            onPressed: () => widget.onServingsChanged(servings + 0.5),
          ),
        ],
      ),
    ];
  }
}

/// The two foods side by side.
class _ComparisonCard extends StatelessWidget {
  const _ComparisonCard({required this.comparison});

  final FoodComparison comparison;

  @override
  Widget build(BuildContext context) {
    final a = comparison.first;
    final b = comparison.second;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Table(
          columnWidths: const {
            0: FlexColumnWidth(2),
            1: FlexColumnWidth(3),
            2: FlexColumnWidth(3),
          },
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          children: [
            _row('', a.food.name, b.food.name, bold: true),
            _row('Serving', _serving(a), _serving(b)),
            _row(
              'Calories',
              '${a.nutrients.calories.round()} kcal',
              '${b.nutrients.calories.round()} kcal',
            ),
            _row(
              'Protein',
              formatGrams(a.nutrients.proteinG),
              formatGrams(b.nutrients.proteinG),
            ),
            _row(
              'Carbs',
              formatGrams(a.nutrients.carbsG),
              formatGrams(b.nutrients.carbsG),
            ),
            _row(
              'Fat',
              formatGrams(a.nutrients.fatG),
              formatGrams(b.nutrients.fatG),
            ),
          ],
        ),
      ),
    );
  }

  String _serving(ComparedFood c) => '${c.servings} x ${c.food.serving}';

  TableRow _row(String label, String first, String second,
      {bool bold = false}) {
    final style = bold ? const TextStyle(fontWeight: FontWeight.bold) : null;
    Widget cell(String text, TextStyle? style) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Text(text, style: style),
        );
    return TableRow(
      children: [
        cell(label, const TextStyle(fontWeight: FontWeight.bold)),
        cell(first, style),
        cell(second, style),
      ],
    );
  }
}
