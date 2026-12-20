import 'package:material_ui/material_ui.dart';

import '../data/app_database.dart';
import '../models/food_item.dart';
import '../models/meal_log.dart';
import '../models/planned_meal.dart';
import '../models/user_settings.dart';
import '../services/dietary_checker.dart';
import 'dietary_widgets.dart';
import 'today_plate.dart';
import '../theme/app_theme.dart';

class MealPlanningScreen extends StatefulWidget {
  const MealPlanningScreen({super.key});

  @override
  State<MealPlanningScreen> createState() => _MealPlanningScreenState();
}

class _MealPlanningScreenState extends State<MealPlanningScreen> {
  DateTime _selectedDate = DateTime.now();
  late Future<List<PlannedMeal>> _plannedMeals;
  bool _saving = false;

  DietaryChecker _checker = DietaryChecker(null);
  UserSettings _settings = const UserSettings();

  @override
  void initState() {
    super.initState();
    _plannedMeals = AppDatabase.instance.getPlannedMealsForDate(_selectedDate);
    _loadRestrictions();
    AppDatabase.instance.changes.addListener(_loadRestrictions);
  }

  @override
  void dispose() {
    AppDatabase.instance.changes.removeListener(_loadRestrictions);
    super.dispose();
  }

  /// Allergies, diet and conditions change when the profile is saved.
  Future<void> _loadRestrictions() async {
    try {
      final profile = await AppDatabase.instance.getProfile();
      final settings = await AppDatabase.instance.getSettings();
      if (!mounted) return;
      setState(() {
        _checker = DietaryChecker(profile);
        _settings = settings;
      });
    } catch (e) {
      debugPrint('Could not load dietary profile: $e');
    }
  }

  /// Warnings for a planned meal, using the food's per-serving nutrients.
  List<FoodWarning> _warningsFor(PlannedMeal meal) {
    final s = meal.servings > 0 ? meal.servings : 1;
    return _checker.checkNamed(
      meal.foodName,
      carbsG: meal.carbsG / s,
      fatG: meal.fatG / s,
      proteinG: meal.proteinG / s,
    );
  }

  void _refreshMeals() {
    setState(() {
      _plannedMeals = AppDatabase.instance.getPlannedMealsForDate(_selectedDate);
    });
  }

  void _changeDate(int days) {
    setState(() {
      _selectedDate = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day + days,
      );
      _plannedMeals = AppDatabase.instance.getPlannedMealsForDate(_selectedDate);
    });
  }

  // Search for a food in the existing Singapore food database.
  Future<FoodItem?> _chooseFood() {
    String query = '';

    return showDialog<FoodItem>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Choose Food'),
          content: SizedBox(
            width: 280,
            height: 330,
            child: Column(
              children: [
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Search food',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (value) {
                    setDialogState(() => query = value);
                  },
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: FutureBuilder<List<FoodItem>>(
                    future: AppDatabase.instance.searchFoods(query),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snapshot.hasError) {
                        return const Center(child: Text('Unable to load foods.'));
                      }

                      final all = snapshot.data ?? [];
                      final foods = [
                        for (final f in all)
                          if (!_settings.hideAvoidFoods || !_checker.shouldAvoid(f)) f,
                      ];
                      if (foods.isEmpty) {
                        return Center(
                          child: Text(all.isEmpty
                              ? 'No matching foods found.'
                              : 'All matching foods clash with your allergies or diet.'),
                        );
                      }

                      return ListView.builder(
                        itemCount: foods.length,
                        itemBuilder: (context, index) {
                          final food = foods[index];
                          final warnings = _checker.check(food);
                          return ListTile(
                            title: Text(food.name),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${food.serving} - '
                                  '${food.caloriesPerServing.toStringAsFixed(0)} kcal',
                                ),
                                FoodWarningText(warnings: warnings),
                              ],
                            ),
                            trailing: FoodWarningIcon(warnings: warnings),
                            onTap: () => Navigator.of(dialogContext).pop(food),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }

  // Ask how many servings to plan.
  Future<double?> _chooseServings(FoodItem food) {
    String entered = '1';
    String? errorMessage;

    return showDialog<double>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Plan ${food.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${food.serving} = '
                '${food.caloriesPerServing.toStringAsFixed(0)} kcal',
              ),
              const SizedBox(height: 16),
              TextFormField(
                initialValue: '1',
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Number of servings',
                  border: const OutlineInputBorder(),
                  errorText: errorMessage,
                ),
                onChanged: (value) => entered = value,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final servings = double.tryParse(entered.trim());
                if (servings == null || !servings.isFinite || servings <= 0) {
                  setDialogState(() {
                    errorMessage = 'Enter a number greater than 0';
                  });
                  return;
                }
                Navigator.of(dialogContext).pop(servings);
              },
              child: const Text('Add to Plan'),
            ),
          ],
        ),
      ),
    );
  }

  // Add a planned meal without changing the actual food diary.
  Future<void> _addFood(MealType mealType) async {
    final date = _selectedDate;
    final food = await _chooseFood();
    if (!mounted || food == null) return;

    // Alert before planning a food that clashes with allergies or diet.
    final ok = await confirmFoodWarnings(context, food.name, _checker.check(food),
        action: 'Plan anyway');
    if (!mounted || !ok) return;

    final servings = await _chooseServings(food);
    if (!mounted || servings == null) return;

    setState(() => _saving = true);
    try {
      final meal = PlannedMeal.fromFood(
        food: food,
        servings: servings,
        mealType: mealType,
        plannedDate: date,
      );
      await AppDatabase.instance.insertPlannedMeal(meal);
      if (!mounted) return;
      _refreshMeals();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Food added to meal plan')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to save meal: $error')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // Remove a planned meal after confirmation.
  Future<void> _deleteMeal(PlannedMeal meal) async {
    if (meal.id == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove Planned Meal?'),
        content: Text('Remove ${meal.foodName} from your meal plan?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    try {
      await AppDatabase.instance.deletePlannedMeal(meal.id!);
      if (!mounted) return;
      _refreshMeals();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Planned meal removed')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to remove meal: $error')),
      );
    }
  }

  // Edit the serving quantity and meal category.
  Future<void> _editMeal(PlannedMeal meal) async {
    if (meal.id == null || meal.servings <= 0) return;

    String entered = meal.servings.toString();
    MealType selectedType = meal.mealType;
    String? errorMessage;

    final updatedMeal = await showDialog<PlannedMeal>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Edit ${meal.foodName}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Food: ${meal.foodName}'),
              const SizedBox(height: 16),
              TextFormField(
                initialValue: entered,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Number of servings',
                  border: const OutlineInputBorder(),
                  errorText: errorMessage,
                ),
                onChanged: (value) => entered = value,
              ),
              const SizedBox(height: 16),
              const Text('Meal Category'),
              DropdownButton<MealType>(
                value: selectedType,
                isExpanded: true,
                items: MealType.values.map((type) {
                  return DropdownMenuItem<MealType>(
                    value: type,
                    child: Text(type.label),
                  );
                }).toList(),
                onChanged: (type) {
                  if (type != null) {
                    setDialogState(() => selectedType = type);
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final servings = double.tryParse(entered.trim());
                if (servings == null || !servings.isFinite || servings <= 0) {
                  setDialogState(() {
                    errorMessage = 'Enter a number greater than 0';
                  });
                  return;
                }

                // Meal nutrients are saved as totals, so scale them together.
                final ratio = servings / meal.servings;
                final updated = PlannedMeal(
                  id: meal.id,
                  foodId: meal.foodId,
                  foodName: meal.foodName,
                  servings: servings,
                  calories: meal.calories * ratio,
                  proteinG: meal.proteinG * ratio,
                  carbsG: meal.carbsG * ratio,
                  fatG: meal.fatG * ratio,
                  mealType: selectedType,
                  plannedDate: meal.plannedDate,
                );
                Navigator.of(dialogContext).pop(updated);
              },
              child: const Text('Save Changes'),
            ),
          ],
        ),
      ),
    );

    if (!mounted || updatedMeal == null) return;

    try {
      await AppDatabase.instance.updatePlannedMeal(updatedMeal);
      if (!mounted) return;
      _refreshMeals();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Planned meal updated')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to update meal: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateText = MaterialLocalizations.of(context).formatMediumDate(_selectedDate);

    return Scaffold(
      appBar: AppBar(title: const Text('Plan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: () => _changeDate(-1),
                icon: const Icon(Icons.chevron_left),
                tooltip: 'Previous day',
              ),
              Text(dateText, style: Theme.of(context).textTheme.titleMedium),
              IconButton(
                onPressed: () => _changeDate(1),
                icon: const Icon(Icons.chevron_right),
                tooltip: 'Next day',
              ),
            ],
          ),
          const SizedBox(height: 16),
          FutureBuilder<List<PlannedMeal>>(
            future: _plannedMeals,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return const Text('Unable to load planned meals.');
              }

              final meals = snapshot.data ?? [];
              final totalCalories = meals.fold<double>(
                0,
                (total, meal) => total + meal.calories,
              );

              final clashes = [
                for (final meal in meals)
                  if (_warningsFor(meal).any((w) => w.level == WarningLevel.avoid))
                    meal.foodName,
              ];
              final cautions = meals
                  .where((m) => _warningsFor(m).isNotEmpty)
                  .length - clashes.length;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (clashes.isNotEmpty)
                    _PlanAlertBanner(
                      color: Theme.of(context).colorScheme.error,
                      icon: Icons.block,
                      text: 'Food alert: ${clashes.join(', ')} '
                          '${clashes.length == 1 ? 'clashes' : 'clash'} with your '
                          'allergies or diet. Check the details below.',
                    ),
                  if (cautions > 0)
                    _PlanAlertBanner(
                      color: AppColors.teh,
                      icon: Icons.warning_amber_rounded,
                      text: '$cautions planned food${cautions == 1 ? ' has' : 's have'} '
                          'a health caution for your medical conditions.',
                    ),
                  for (final mealType in MealType.values)
                    Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        children: [
                          ListTile(
                            // Same colour as this meal on the Today plate.
                            leading: Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                  color: mealColor(mealType), shape: BoxShape.circle),
                            ),
                            minLeadingWidth: 12,
                            title: Text(mealType.label,
                                style: Theme.of(context).textTheme.titleLarge),
                            trailing: IconButton(
                              icon: const Icon(Icons.add_circle_outline),
                              tooltip: 'Add ${mealType.label}',
                              onPressed: _saving ? null : () => _addFood(mealType),
                            ),
                          ),
                          if (!meals.any((meal) => meal.mealType == mealType))
                            Padding(
                              padding: const EdgeInsets.fromLTRB(52, 0, 20, 16),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Text('Nothing planned yet. Tap + to add a food.',
                                    style: Theme.of(context).textTheme.bodySmall),
                              ),
                            ),
                          for (final meal in meals.where(
                            (meal) => meal.mealType == mealType,
                          ))
                            ListTile(
                              leading: FoodWarningIcon(warnings: _warningsFor(meal)),
                              title: Text(meal.foodName),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${meal.servings} servings · '
                                    '${meal.calories.toStringAsFixed(0)} kcal',
                                  ),
                                  FoodWarningText(warnings: _warningsFor(meal)),
                                ],
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined),
                                    tooltip: 'Edit planned meal',
                                    onPressed: () => _editMeal(meal),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline),
                                    tooltip: 'Remove planned meal',
                                    onPressed: () => _deleteMeal(meal),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  Card(
                    child: ListTile(
                      title: const Text('Total Planned Calories'),
                      trailing: Text(
                        '${totalCalories.toStringAsFixed(0)} kcal',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}


class _PlanAlertBanner extends StatelessWidget {
  const _PlanAlertBanner({
    required this.color,
    required this.icon,
    required this.text,
  });

  final Color color;
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
