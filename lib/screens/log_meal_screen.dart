import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../data/app_database.dart';
import '../models/food_item.dart';
import '../models/meal_log.dart';
import '../services/calorie_calculator.dart';

/// Minimal food logging screen so the calorie calculation and reports have
/// data to work with. Replace/extend with your full Feature 3 UI.
class LogMealScreen extends StatefulWidget {
  const LogMealScreen({super.key});

  @override
  State<LogMealScreen> createState() => _LogMealScreenState();
}

class _LogMealScreenState extends State<LogMealScreen> {
  final _searchController = TextEditingController();
  late Future<List<FoodItem>> _foods = AppDatabase.instance.searchFoods('');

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
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('${food.name} logged')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Log a Meal')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search Singapore foods',
                border: OutlineInputBorder(),
              ),
              onChanged: (text) => setState(() {
                _foods = AppDatabase.instance.searchFoods(text);
              }),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<FoodItem>>(
              future: _foods,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                final foods = snap.data ?? [];
                if (foods.isEmpty) {
                  return const Center(child: Text('No foods found'));
                }
                return ListView.separated(
                  itemCount: foods.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final food = foods[i];
                    return ListTile(
                      title: Text(food.name),
                      subtitle: Text(
                        '${food.serving} · P ${formatGrams(food.proteinG)}'
                        ' · C ${formatGrams(food.carbsG)}'
                        ' · F ${formatGrams(food.fatG)}',
                      ),
                      trailing: Text('${food.caloriesPerServing.round()} kcal'),
                      onTap: () => _openLogDialog(food),
                    );
                  },
                );
              },
            ),
          ),
        ],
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
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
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
    await AppDatabase.instance.insertMealLog(log);
    if (!mounted) return;
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final food = widget.food;
    final n = _nutrients;
    return AlertDialog(
      title: Text(food.name),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '1 serving = ${food.serving} (${food.caloriesPerServing.round()} kcal)',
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
                DropdownMenuItem(value: t, child: Text(t.label)),
            ],
            onChanged: (t) => setState(() => _mealType = t ?? _mealType),
          ),
          TextButton.icon(
            icon: const Icon(Icons.calendar_today, size: 18),
            label: Text(DateFormat('EEE, d MMM yyyy').format(_date)),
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
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
