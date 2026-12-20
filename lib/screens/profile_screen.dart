import 'package:material_ui/material_ui.dart';

import '../data/app_database.dart';
import '../models/account.dart';
import '../models/dietary.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/goal_calculator.dart';
import '../theme/app_theme.dart';
import 'logout_dialog.dart';
import 'preferences_screen.dart';

/// Dietary profile (Feature 2) and the personal goals worked out from it
/// (Feature 6). Saved on the device only.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.auth, required this.user});

  final AuthService auth;
  final UserAccount user;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _age = TextEditingController();
  final _height = TextEditingController();
  final _weight = TextEditingController();
  final _allergies = TextEditingController();

  Sex? _sex;
  String? _sexError;
  ActivityLevel _activity = ActivityLevel.light;
  GoalType _goal = GoalType.maintain;
  DietaryPreference _diet = DietaryPreference.none;
  Set<Allergen> _allergens = {};
  Set<MedicalCondition> _conditions = {};

  bool _loading = true;
  GoalPlan? _plan;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _age.dispose();
    _height.dispose();
    _weight.dispose();
    _allergies.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final p = await AppDatabase.instance.getProfile();
    if (!mounted) return;
    setState(() {
      if (p != null) {
        _age.text = p.age.toString();
        _height.text = _plain(p.heightCm);
        _weight.text = _plain(p.weightKg);
        _allergies.text = p.allergies;
        _sex = p.sex;
        _activity = p.activity;
        _goal = p.goal;
        _diet = p.dietaryPreference;
        _allergens = {...p.allergens};
        _conditions = {...p.conditions};
        _plan = GoalCalculator.calculate(p);
      }
      _loading = false;
    });
  }

  /// 70.0 -> "70", 70.5 -> "70.5"
  String _plain(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  Future<void> _save() async {
    final sexChosen = _sex != null;
    setState(() => _sexError = sexChosen ? null : 'Please choose one');
    final fieldsValid = _formKey.currentState?.validate() ?? false;
    if (!fieldsValid || !sexChosen) return;

    final profile = UserProfile(
      age: int.parse(_age.text.trim()),
      sex: _sex!,
      heightCm: double.parse(_height.text.trim()),
      weightKg: double.parse(_weight.text.trim()),
      activity: _activity,
      goal: _goal,
      dietaryPreference: _diet,
      allergies: _allergies.text.trim(),
      allergens: _allergens,
      conditions: _conditions,
    );
    await AppDatabase.instance.saveProfile(profile);
    if (!mounted) return;
    setState(() => _plan = GoalCalculator.calculate(profile));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile saved')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile & Goals'),
        actions: [
          IconButton(
            tooltip: 'Recommendations and reminders',
            icon: const Icon(Icons.tune),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const PreferencesScreen())),
          ),
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: () => confirmLogout(context, widget.auth),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _AccountCard(user: widget.user),
                  const SizedBox(height: 16),
                  if (_plan != null) ...[
                    _PlanCard(plan: _plan!),
                    const SizedBox(height: 24),
                  ],
                  Text('About you', style: textTheme.titleMedium),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _age,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Age (years)',
                      border: OutlineInputBorder(),
                    ),
                    validator: ProfileValidator.age,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _height,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Height (cm)',
                            border: OutlineInputBorder(),
                          ),
                          validator: ProfileValidator.heightCm,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _weight,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Weight (kg)',
                            border: OutlineInputBorder(),
                          ),
                          validator: ProfileValidator.weightKg,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text('Sex (used in the calorie formula)', style: textTheme.titleSmall),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final s in Sex.values)
                        ChoiceChip(
                          label: Text(s.label),
                          selected: _sex == s,
                          onSelected: (_) => setState(() => _sex = s),
                        ),
                    ],
                  ),
                  if (_sexError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        _sexError!,
                        style: TextStyle(color: Theme.of(context).colorScheme.error),
                      ),
                    ),
                  const SizedBox(height: 24),
                  Text('Activity level', style: textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final a in ActivityLevel.values)
                        ChoiceChip(
                          label: Text(a.label),
                          selected: _activity == a,
                          onSelected: (_) => setState(() => _activity = a),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(_activity.description, style: textTheme.bodySmall),
                  const SizedBox(height: 24),
                  Text('Your goal', style: textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final g in GoalType.values)
                        ChoiceChip(
                          label: Text(g.label),
                          selected: _goal == g,
                          onSelected: (_) => setState(() => _goal = g),
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text('Food preferences', style: textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final d in DietaryPreference.values)
                        ChoiceChip(
                          label: Text(d.label),
                          selected: _diet == d,
                          onSelected: (_) => setState(() => _diet = d),
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text('Allergies', style: textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    'Foods with these are hidden or flagged, and you get an '
                    'alert before logging or planning them.',
                    style: textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final a in Allergen.values)
                        FilterChip(
                          label: Text(a.label),
                          selected: _allergens.contains(a),
                          onSelected: (on) => setState(() =>
                              on ? _allergens.add(a) : _allergens.remove(a)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _allergies,
                    decoration: const InputDecoration(
                      labelText: 'Other foods to avoid (optional)',
                      hintText: 'e.g. durian, coriander, beef',
                      helperText: 'Separate with commas',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text('Medical conditions', style: textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    'Foods that are usually high in sugar, salt, fat or protein '
                    'get a caution for the conditions you pick.',
                    style: textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final c in MedicalCondition.values)
                        FilterChip(
                          label: Text(c.label),
                          selected: _conditions.contains(c),
                          onSelected: (on) => setState(() =>
                              on ? _conditions.add(c) : _conditions.remove(c)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: _save,
                    icon: const Icon(Icons.check),
                    label: const Text('Save and calculate my goals'),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Targets are general estimates and not medical advice. If you have '
                    'a medical condition (for example kidney disease or diabetes), or '
                    'you are pregnant, check your targets with a doctor or dietitian. '
                    'Your details stay on this device.',
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
            ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.plan});
  final GoalPlan plan;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Your daily targets', style: textTheme.titleMedium),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _Big(label: 'Calories', value: '${plan.calorieGoal.round()} kcal'),
                _Big(label: 'Protein', value: '${plan.proteinTargetG.round()} g'),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Goal applied: ${plan.effectiveGoal.label}\n'
              'Resting energy (BMR): ${plan.bmr.round()} kcal\n'
              'Maintenance with your activity: ${plan.tdee.round()} kcal\n'
              'BMI: ${plan.bmi.toStringAsFixed(1)}',
              style: textTheme.bodySmall,
            ),
            for (final note in plan.notes) ...[
              const SizedBox(height: 8),
              Text(note, style: const TextStyle(color: AppColors.teh)),
            ],
          ],
        ),
      ),
    );
  }
}

class _Big extends StatelessWidget {
  const _Big({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: Theme.of(context).textTheme.headlineSmall),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}


/// Who is signed in (name, email, role).
class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.user});

  final UserAccount user;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.account_circle, size: 40),
        title: Text(user.displayName),
        subtitle: Text(user.email),
        trailing: Chip(label: Text(user.role.label)),
      ),
    );
  }
}
