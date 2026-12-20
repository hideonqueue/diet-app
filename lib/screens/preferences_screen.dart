import 'package:material_ui/material_ui.dart';

import '../data/app_database.dart';
import '../models/meal_log.dart';
import '../models/user_settings.dart';
import '../services/reminder_service.dart';

/// Customise recommendations, food list filtering and meal reminders.
/// Every change is saved straight away.
class PreferencesScreen extends StatefulWidget {
  const PreferencesScreen({super.key});

  @override
  State<PreferencesScreen> createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends State<PreferencesScreen> {
  UserSettings? _settings;
  List<String> _categories = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = AppDatabase.instance;
    final settings = await db.getSettings();
    final foods = await db.searchFoods('');
    final categories = {for (final f in foods) f.category}.toList()..sort();
    if (!mounted) return;
    setState(() {
      _settings = settings;
      _categories = categories;
    });
  }

  Future<void> _update(UserSettings settings, {bool reminders = false}) async {
    setState(() => _settings = settings);
    await AppDatabase.instance.saveSettings(settings);
    if (reminders) await ReminderService.instance.refresh();
  }

  Future<void> _toggleReminders(bool on) async {
    final s = _settings!;
    if (on) {
      final allowed = await ReminderService.instance.requestPermission();
      if (!mounted) return;
      if (!allowed) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Notifications are turned off for this app. '
              'Allow them in your phone settings to get reminders.'),
        ));
        return;
      }
    }
    await _update(s.copyWith(remindersEnabled: on), reminders: true);
  }

  Future<TimeOfDay?> _pickTime(int hour, int minute) => showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: hour, minute: minute),
      );

  Future<void> _editMealReminder(MealReminder r) async {
    final t = await _pickTime(r.hour, r.minute);
    if (t == null || !mounted) return;
    final s = _settings!;
    await _update(
      s.copyWith(mealReminders: [
        for (final m in s.mealReminders)
          m.meal == r.meal ? m.copyWith(hour: t.hour, minute: t.minute) : m,
      ]),
      reminders: true,
    );
  }

  String _time(int hour, int minute) =>
      MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay(hour: hour, minute: minute));

  @override
  Widget build(BuildContext context) {
    final s = _settings;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Recommendations & reminders')),
      body: s == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                // ---- Recommendations ----
                _Header('Recommendations'),
                SwitchListTile(
                  title: const Text('Show "Recommended for you"'),
                  subtitle: const Text('On the Log screen'),
                  value: s.showRecommendations,
                  onChanged: (v) => _update(s.copyWith(showRecommendations: v)),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Text('Focus on', style: textTheme.titleSmall),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final f in RecommendationFocus.values)
                        ChoiceChip(
                          label: Text(f.label),
                          selected: s.focus == f,
                          onSelected: (_) => _update(s.copyWith(focus: f)),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Text('Favourite kinds of food', style: textTheme.titleSmall),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 4),
                  child: Text('These are suggested first.', style: textTheme.bodySmall),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final c in _categories)
                        FilterChip(
                          label: Text(c),
                          selected: s.preferredCategories.contains(c),
                          onSelected: (on) => _update(s.copyWith(
                            preferredCategories: on
                                ? {...s.preferredCategories, c}
                                : ({...s.preferredCategories}..remove(c)),
                          )),
                        ),
                    ],
                  ),
                ),
                SwitchListTile(
                  title: const Text('Leave out foods with a health caution'),
                  subtitle: const Text(
                      'For example high salt or sugar, based on your medical conditions. '
                      'Foods you are allergic to are always left out.'),
                  value: s.hideCautionFoods,
                  onChanged: (v) => _update(s.copyWith(hideCautionFoods: v)),
                ),
                if (s.hiddenFoods.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                    child: Text('Foods you marked "Not for me"', style: textTheme.titleSmall),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        for (final name in s.hiddenFoods.toList()..sort())
                          InputChip(
                            label: Text(name),
                            onDeleted: () => _update(s.copyWith(
                                hiddenFoods: {...s.hiddenFoods}..remove(name))),
                            deleteButtonTooltipMessage: 'Suggest again',
                          ),
                      ],
                    ),
                  ),
                ],

                // ---- Food lists ----
                const Divider(height: 32),
                _Header('Food lists'),
                SwitchListTile(
                  title: const Text('Hide foods I should avoid'),
                  subtitle: const Text(
                      'Foods that clash with your allergies, avoid list or diet are '
                      'hidden from search. When off, they are shown with a warning.'),
                  value: s.hideAvoidFoods,
                  onChanged: (v) => _update(s.copyWith(hideAvoidFoods: v)),
                ),

                // ---- Reminders ----
                const Divider(height: 32),
                _Header('Reminders'),
                if (!ReminderService.isSupported)
                  const ListTile(
                    leading: Icon(Icons.info_outline),
                    title: Text('Reminders work on Android phones, iPhones and Macs.'),
                  )
                else ...[
                  SwitchListTile(
                    title: const Text('Meal reminders'),
                    subtitle: const Text(
                        "Reminds you to log each meal, with that day's planned food "
                        'and an alert if it clashes with your allergies or diet.'),
                    value: s.remindersEnabled,
                    onChanged: _toggleReminders,
                  ),
                  if (s.remindersEnabled) ...[
                    for (final r in s.mealReminders)
                      ListTile(
                        contentPadding: const EdgeInsets.only(left: 32, right: 16),
                        title: Text(r.meal.label),
                        subtitle: Text(_time(r.hour, r.minute)),
                        onTap: r.enabled ? () => _editMealReminder(r) : null,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Change time',
                              icon: const Icon(Icons.schedule),
                              onPressed: r.enabled ? () => _editMealReminder(r) : null,
                            ),
                            Switch(
                              value: r.enabled,
                              onChanged: (v) => _update(
                                s.copyWith(mealReminders: [
                                  for (final m in s.mealReminders)
                                    m.meal == r.meal ? m.copyWith(enabled: v) : m,
                                ]),
                                reminders: true,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ListTile(
                      contentPadding: const EdgeInsets.only(left: 32, right: 16),
                      title: const Text("Plan tomorrow's meals"),
                      subtitle: Text(
                          '${_time(s.planReminderHour, s.planReminderMinute)}, '
                          'only when tomorrow has no plan yet'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Change time',
                            icon: const Icon(Icons.schedule),
                            onPressed: s.planReminderEnabled
                                ? () async {
                                    final t = await _pickTime(
                                        s.planReminderHour, s.planReminderMinute);
                                    if (t == null || !mounted) return;
                                    await _update(
                                      s.copyWith(
                                          planReminderHour: t.hour,
                                          planReminderMinute: t.minute),
                                      reminders: true,
                                    );
                                  }
                                : null,
                          ),
                          Switch(
                            value: s.planReminderEnabled,
                            onChanged: (v) => _update(
                                s.copyWith(planReminderEnabled: v),
                                reminders: true),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(32, 4, 16, 8),
                      child: Text(
                        "Today's reminder is skipped once you've logged that meal.",
                        style: textTheme.bodySmall,
                      ),
                    ),
                  ],
                ],
              ],
            ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
        child: Text(
          text,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(color: Theme.of(context).colorScheme.primary),
        ),
      );
}
