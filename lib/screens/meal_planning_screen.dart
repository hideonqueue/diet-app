import 'package:material_ui/material_ui.dart';

import '../data/app_database.dart';
import '../models/food_item.dart';
import '../models/meal_log.dart';
import '../models/planned_meal.dart';

class MealPlanningScreen extends StatefulWidget {
  const MealPlanningScreen({super.key});

  @override
  State<MealPlanningScreen> createState() => _MealPlanningScreenState();
}

class _MealPlanningScreenState extends State<MealPlanningScreen> {
  DateTime _selectedDate = DateTime.now();
  late Future<List<PlannedMeal>> _plannedMeals;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _plannedMeals = AppDatabase.instance.getPlannedMealsForDate(_selectedDate);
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

                      final foods = snapshot.data ?? [];
                      if (foods.isEmpty) {
                        return const Center(child: Text('No matching foods found.'));
                      }

                      return ListView.builder(
                        itemCount: foods.length,
                        itemBuilder: (context, index) {
                          final food = foods[index];
                          return ListTile(
                            title: Text(food.name),
                            subtitle: Text(
                              '${food.serving} - '
                              '${food.caloriesPerServing.toStringAsFixed(0)} kcal',
                            ),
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
      appBar: AppBar(title: const Text('Meal Planning')),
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

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final mealType in MealType.values)
                    Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        children: [
                          ListTile(
                            leading: const Icon(Icons.restaurant_outlined),
                            title: Text(mealType.label),
                            trailing: IconButton(
                              icon: const Icon(Icons.add_circle_outline),
                              tooltip: 'Add ${mealType.label}',
                              onPressed: _saving ? null : () => _addFood(mealType),
                            ),
                          ),
                          if (!meals.any((meal) => meal.mealType == mealType))
                            const Padding(
                              padding: EdgeInsets.only(bottom: 16),
                              child: Text('No food planned yet'),
                            ),
                          for (final meal in meals.where(
                            (meal) => meal.mealType == mealType,
                          ))
                            ListTile(
                              title: Text(meal.foodName),
                              subtitle: Text(
                                '${meal.servings} servings · '
                                '${meal.calories.toStringAsFixed(0)} kcal',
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
