import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../data/app_database.dart';
import '../models/meal_log.dart';
import '../services/calorie_calculator.dart';
import '../services/goal_calculator.dart';
import '../services/report_service.dart';
import 'pie_chart.dart';

/// Daily / Weekly / Monthly calorie and macro reports.
class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Reports'),
          bottom: const TabBar(
            tabs: [Tab(text: 'Daily'), Tab(text: 'Weekly'), Tab(text: 'Monthly')],
          ),
        ),
        body: const TabBarView(
          children: [
            ReportView(period: ReportPeriod.daily),
            ReportView(period: ReportPeriod.weekly),
            ReportView(period: ReportPeriod.monthly),
          ],
        ),
      ),
    );
  }
}

class ReportView extends StatefulWidget {
  const ReportView({super.key, required this.period});
  final ReportPeriod period;

  @override
  State<ReportView> createState() => _ReportViewState();
}

class _ReportViewState extends State<ReportView> {
  final _service = ReportService();
  DateTime _anchor = DateTime.now();
  late Future<CalorieReport> _future = _load();

  Future<CalorieReport> _load() => _service.build(widget.period, _anchor);

  @override
  void initState() {
    super.initState();
    AppDatabase.instance.changes.addListener(_onDataChanged);
  }

  @override
  void dispose() {
    AppDatabase.instance.changes.removeListener(_onDataChanged);
    super.dispose();
  }

  void _onDataChanged() {
    if (!mounted) return;
    setState(() => _future = _load());
  }

  void _shift(int step) {
    setState(() {
      switch (widget.period) {
        case ReportPeriod.daily:
          _anchor = DateTime(_anchor.year, _anchor.month, _anchor.day + step);
        case ReportPeriod.weekly:
          _anchor = DateTime(_anchor.year, _anchor.month, _anchor.day + 7 * step);
        case ReportPeriod.monthly:
          _anchor = DateTime(_anchor.year, _anchor.month + step, 1);
      }
      _future = _load();
    });
  }

  String _rangeLabel() {
    final range = ReportService.rangeFor(widget.period, _anchor);
    switch (widget.period) {
      case ReportPeriod.daily:
        return DateFormat('EEE, d MMM yyyy').format(range.start);
      case ReportPeriod.weekly:
        final last = DateTime(
          range.endExclusive.year, range.endExclusive.month, range.endExclusive.day - 1);
        final f = DateFormat('d MMM');
        return '${f.format(range.start)} – ${f.format(last)}';
      case ReportPeriod.monthly:
        return DateFormat('MMMM yyyy').format(range.start);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => _shift(-1)),
            Text(_rangeLabel(), style: Theme.of(context).textTheme.titleMedium),
            IconButton(icon: const Icon(Icons.chevron_right), onPressed: () => _shift(1)),
          ],
        ),
        Expanded(
          child: FutureBuilder<CalorieReport>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snap.hasError) {
                return Center(child: Text('Could not load report: ${snap.error}'));
              }
              final report = snap.data!;
              return widget.period == ReportPeriod.daily
                  ? _DailyBody(report: report)
                  : _RangeBody(report: report);
            },
          ),
        ),
      ],
    );
  }
}

String _fmtServings(double s) => s == s.roundToDouble() ? s.toInt().toString() : s.toString();

String _pct(double share) => '${(share * 100).round()}%';

class _DailyBody extends StatelessWidget {
  const _DailyBody({required this.report});
  final CalorieReport report;

  @override
  Widget build(BuildContext context) {
    final goal = report.targets.calorieGoal;
    final n = report.totals;
    final total = n.calories;
    final diff = CalorieCalculator.remaining(goal: goal, consumed: total);
    final progress = math.min(CalorieCalculator.progress(consumed: total, goal: goal), 1.0);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('${total.round()} kcal', style: Theme.of(context).textTheme.headlineMedium),
        Text('Goal: ${goal.round()} kcal${report.targets.isPersonalised ? " (personal)" : ""}'),
        if (!report.targets.isPersonalised) const _GoalNote(),
        const SizedBox(height: 8),
        LinearProgressIndicator(value: progress, minHeight: 10),
        const SizedBox(height: 8),
        Text(
          diff >= 0 ? '${diff.round()} kcal remaining' : '${(-diff).round()} kcal over goal',
          style: TextStyle(color: diff >= 0 ? null : Colors.orange),
        ),
        const Divider(height: 32),
        Text('Macros', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _Stat(label: 'Protein', value: formatGrams(n.proteinG)),
            _Stat(label: 'Carbs', value: formatGrams(n.carbsG)),
            _Stat(label: 'Fat', value: formatGrams(n.fatG)),
          ],
        ),
        if (report.targets.proteinTargetG != null) ...[
          const SizedBox(height: 12),
          _ProteinProgress(consumed: n.proteinG, target: report.targets.proteinTargetG!),
        ],
        const SizedBox(height: 16),
        Text('Where your calories come from',
            style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        MacroDonut(nutrients: n),
        Text(
          'Share of energy: protein and carbs 4 kcal per gram, fat 9 kcal per gram.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const Divider(height: 32),
        Text('By meal', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        MealDonut(caloriesByMeal: report.caloriesByMealType),
        const SizedBox(height: 8),
        for (final type in MealType.values)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text(type.label),
            trailing: Text('${(report.caloriesByMealType[type] ?? 0).round()} kcal'),
          ),
        const Divider(height: 32),
        Text('Entries', style: Theme.of(context).textTheme.titleSmall),
        if (report.logs.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text('No meals logged for this day.'),
          ),
        for (final log in report.logs)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('${log.foodName} × ${_fmtServings(log.servings)}'),
            subtitle: Text(
              '${log.mealType.label} · ${DateFormat.jm().format(log.loggedAt)}\n'
              'P ${formatGrams(log.proteinG)} · C ${formatGrams(log.carbsG)} · F ${formatGrams(log.fatG)}',
            ),
            isThreeLine: true,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${log.calories.round()} kcal'),
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => AppDatabase.instance.deleteMealLog(log.id!),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _RangeBody extends StatelessWidget {
  const _RangeBody({required this.report});
  final CalorieReport report;

  @override
  Widget build(BuildContext context) {
    final goal = report.targets.calorieGoal;
    final daysOver = report.days.where((d) => d.calories > goal).length;
    final avg = report.averageNutrientsPerLoggedDay;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _Stat(label: 'Total', value: '${report.totalCalories.round()} kcal'),
            _Stat(label: 'Avg / logged day', value: '${report.averagePerLoggedDay.round()} kcal'),
            _Stat(label: 'Days over goal', value: '$daysOver'),
          ],
        ),
        const SizedBox(height: 16),
        Text('Average macros per logged day', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _Stat(label: 'Protein', value: formatGrams(avg.proteinG)),
            _Stat(label: 'Carbs', value: formatGrams(avg.carbsG)),
            _Stat(label: 'Fat', value: formatGrams(avg.fatG)),
          ],
        ),
        if (report.targets.proteinTargetG != null && report.daysLogged > 0) ...[
          const SizedBox(height: 8),
          Center(
            child: Text(
              'Protein target: ${report.targets.proteinTargetG!.round()} g a day. '
              'Your average is ${_proteinStatusLabel(GoalCalculator.proteinStatus(consumedG: avg.proteinG, targetG: report.targets.proteinTargetG!)).toLowerCase()}.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
        if (!report.targets.isPersonalised) ...[
          const SizedBox(height: 8),
          const _GoalNote(),
        ],
        const SizedBox(height: 24),
        Text('Where your calories come from',
            style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        MacroDonut(nutrients: report.totals),
        const SizedBox(height: 24),
        Text('Calories by meal', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        MealDonut(caloriesByMeal: report.caloriesByMealType),
        const SizedBox(height: 24),
        DayBarChart(days: report.days, goal: goal),
        const SizedBox(height: 8),
        Text(
          'Red line = daily goal (${goal.round()} kcal). Orange bars are over the goal.\n'
          'Days logged: ${report.daysLogged} of ${report.days.length}.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

String _proteinStatusLabel(ProteinStatus s) => switch (s) {
      ProteinStatus.below => 'Below target',
      ProteinStatus.within => 'Within target',
      ProteinStatus.above => 'Above target',
    };

/// Shown while the user hasn't filled in their profile yet.
class _GoalNote extends StatelessWidget {
  const _GoalNote();

  @override
  Widget build(BuildContext context) {
    return Text(
      'Using the standard 2000 kcal goal. Add your details in the Profile tab '
      'for a personal calorie goal and protein target.',
      style: Theme.of(context).textTheme.bodySmall,
    );
  }
}

/// Protein eaten vs the personal target (Feature 8).
class _ProteinProgress extends StatelessWidget {
  const _ProteinProgress({required this.consumed, required this.target});
  final double consumed;
  final double target;

  @override
  Widget build(BuildContext context) {
    final status = GoalCalculator.proteinStatus(consumedG: consumed, targetG: target);
    final color = status == ProteinStatus.within ? Colors.green : Colors.orange;
    final ratio = target <= 0 ? 0.0 : math.min(consumed / target, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Protein: ${formatGrams(consumed)} of ${target.round()} g'),
        const SizedBox(height: 4),
        LinearProgressIndicator(value: ratio, minHeight: 8, color: color),
        const SizedBox(height: 4),
        Text(
          _proteinStatusLabel(status),
          style: TextStyle(color: color, fontWeight: FontWeight.w600),
        ),
        Text(
          'Within target means 90% to 120% of your protein target.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: Theme.of(context).textTheme.titleMedium),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

/// Simple bar chart built from plain widgets (no chart package needed).
class DayBarChart extends StatelessWidget {
  const DayBarChart({super.key, required this.days, required this.goal});
  final List<DayTotal> days;
  final double goal;

  static const double _chartHeight = 160;
  static const double _labelHeight = 20;

  String _label(DateTime d) {
    if (days.length <= 7) return DateFormat('E').format(d); // Mon, Tue...
    return (d.day == 1 || d.day % 5 == 0) ? '${d.day}' : '';
  }

  @override
  Widget build(BuildContext context) {
    final maxCalories = days.fold<double>(0, (m, d) => math.max(m, d.calories));
    final maxY = math.max(goal, maxCalories) * 1.1;
    final primary = Theme.of(context).colorScheme.primary;

    return SizedBox(
      height: _chartHeight + _labelHeight,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: _labelHeight + goal / maxY * _chartHeight,
            child: Container(height: 1, color: Colors.redAccent),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final d in days)
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        height: d.calories / maxY * _chartHeight,
                        margin: EdgeInsets.symmetric(horizontal: days.length > 14 ? 1 : 4),
                        decoration: BoxDecoration(
                          color: d.calories > goal ? Colors.orange : primary,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                        ),
                      ),
                      SizedBox(
                        height: _labelHeight,
                        child: Center(
                          child: Text(_label(d.date), style: const TextStyle(fontSize: 10)),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
