import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../models/meal_log.dart';
import '../theme/app_theme.dart';

Color mealColor(MealType meal) => switch (meal) {
      MealType.breakfast => AppColors.breakfast,
      MealType.lunch => AppColors.lunch,
      MealType.dinner => AppColors.dinner,
      MealType.snack => AppColors.snack,
    };

/// Today at a glance, drawn as a melamine hawker plate: the ring fills with
/// each meal's calories in its own colour, and the middle shows what's left.
class TodayPlate extends StatelessWidget {
  const TodayPlate({
    super.key,
    required this.goal,
    required this.byMeal,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    this.proteinTargetG,
    this.isPersonalGoal = true,
  });

  final double goal;
  final Map<MealType, double> byMeal;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final double? proteinTargetG;
  final bool isPersonalGoal;

  double get eaten => byMeal.values.fold(0, (a, b) => a + b);

  @override
  Widget build(BuildContext context) {
    final number = NumberFormat('#,##0');
    final left = goal - eaten;
    final over = left < 0;
    final animate = !MediaQuery.of(context).disableAnimations;

    // Rough gram targets from the calorie goal (protein uses the profile's
    // target when there is one): 50% carbs, 30% fat.
    final carbsTarget = goal * 0.5 / 4;
    final fatTarget = goal * 0.3 / 9;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 18, 16),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Semantics(
                label: over
                    ? '${number.format(-left)} calories over your goal'
                    : '${number.format(left)} calories left of ${number.format(goal)}',
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: animate ? 0 : 1, end: 1),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (context, t, _) => SizedBox(
                    width: 148,
                    height: 148,
                    child: CustomPaint(
                      painter: _PlatePainter(byMeal: byMeal, goal: goal, progress: t),
                      child: Center(
                        child: ExcludeSemantics(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                number.format(left.abs()),
                                style: AppFonts.heading(34,
                                    weight: 780,
                                    width: 80,
                                    color: over ? AppColors.chilli : AppColors.ink,
                                    height: 1),
                              ),
                              Text(
                                over ? 'kcal over' : 'kcal left',
                                style: AppFonts.text(12.5,
                                    weight: 560, color: AppColors.inkSoft, height: 1.2),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${number.format(eaten)} of ${number.format(goal)} kcal',
                      style: AppFonts.heading(19, weight: 700),
                    ),
                    Text(
                      isPersonalGoal ? 'Your daily goal' : 'Standard goal, set yours in Profile',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    _MacroBar('Protein', proteinG, proteinTargetG ?? goal * 0.2 / 4, AppColors.protein),
                    _MacroBar('Carbs', carbsG, carbsTarget, AppColors.carbs),
                    _MacroBar('Fat', fatG, fatTarget, AppColors.fat),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Which colour is which meal, and how much each was.
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              for (final meal in MealType.values)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(color: mealColor(meal), shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${meal.label} ${number.format(byMeal[meal] ?? 0)}',
                      style: AppFonts.text(12.5,
                          weight: (byMeal[meal] ?? 0) > 0 ? 620 : 450,
                          color: (byMeal[meal] ?? 0) > 0 ? AppColors.ink : AppColors.inkSoft),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MacroBar extends StatelessWidget {
  const _MacroBar(this.label, this.grams, this.target, this.color);

  final String label;
  final double grams;
  final double target;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final share = target <= 0 ? 0.0 : (grams / target).clamp(0, 1).toDouble();
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(label, style: AppFonts.text(12.5, weight: 600)),
              const Spacer(),
              Text('${grams.round()} / ${target.round()} g',
                  style: AppFonts.text(12, color: AppColors.inkSoft)),
            ],
          ),
          const SizedBox(height: 3),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: share,
              minHeight: 5,
              color: color,
              backgroundColor: AppColors.tile,
            ),
          ),
        ],
      ),
    );
  }
}

class _PlatePainter extends CustomPainter {
  _PlatePainter({required this.byMeal, required this.goal, required this.progress});

  final Map<MealType, double> byMeal;
  final double goal;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final k = r / 74; // sizes below are for the 148 px plate

    // The plate: a scalloped melamine rim with its green pattern.
    const bumps = 30;
    final rim = Path();
    for (var i = 0; i <= bumps * 8; i++) {
      final a = i / (bumps * 8) * 2 * math.pi;
      final wobble = 1.6 * k * math.cos(a * bumps);
      final p = c + Offset(math.cos(a), math.sin(a)) * (r - 2 * k + wobble);
      i == 0 ? rim.moveTo(p.dx, p.dy) : rim.lineTo(p.dx, p.dy);
    }
    rim.close();
    canvas.drawPath(rim, Paint()..color = AppColors.pandanMist);
    final dot = Paint()..color = AppColors.pandan.withValues(alpha: 0.55);
    for (var i = 0; i < bumps; i++) {
      final a = i / bumps * 2 * math.pi;
      canvas.drawCircle(c + Offset(math.cos(a), math.sin(a)) * (r - 7 * k), 1.6 * k, dot);
    }
    canvas.drawCircle(c, r - 13 * k, Paint()..color = AppColors.paper);

    // The ring: each meal's share of the goal, in meal order from the top.
    final ringR = r - 23 * k;
    final stroke = 13 * k;
    final rect = Rect.fromCircle(center: c, radius: ringR);
    canvas.drawCircle(
        c,
        ringR,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = AppColors.tile);

    final eaten = byMeal.values.fold<double>(0, (a, b) => a + b);
    if (goal <= 0 || eaten <= 0) return;
    // Over the goal: the ring shows the meals' shares of what was eaten.
    final scale = eaten > goal ? eaten : goal;
    final total = 2 * math.pi * progress;
    var start = -math.pi / 2;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;
    for (final meal in MealType.values) {
      final kcal = byMeal[meal] ?? 0;
      if (kcal <= 0) continue;
      final sweep = kcal / scale * total;
      // A small gap between meals, so neighbours stay readable.
      final gap = sweep > 0.08 ? 0.03 : 0.0;
      canvas.drawArc(rect, start + gap / 2, sweep - gap, false, paint..color = mealColor(meal));
      start += sweep;
    }
    if (eaten > goal) {
      canvas.drawCircle(
          c,
          ringR + 9 * k,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5 * k
            ..color = AppColors.chilli.withValues(alpha: progress));
    }
  }

  @override
  bool shouldRepaint(_PlatePainter old) =>
      old.progress != progress || old.goal != goal || old.byMeal != byMeal;
}

/// The plate on its own, as the app's mark (intro and login). [progress]
/// from 0 to 1 fills the ring.
class PlateMark extends StatelessWidget {
  const PlateMark({super.key, this.size = 120, this.progress = 1});

  final double size;
  final double progress;

  static const _sample = {
    MealType.breakfast: 420.0,
    MealType.lunch: 640.0,
    MealType.dinner: 560.0,
    MealType.snack: 180.0,
  };

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _PlatePainter(byMeal: _sample, goal: 2200, progress: progress),
        ),
      );
}
