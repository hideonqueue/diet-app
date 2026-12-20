import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

import '../models/meal_log.dart';
import '../services/calorie_calculator.dart';

/// One slice of a donut chart. [value] sets the slice size; [detail] is the
/// extra text shown beside the label in the legend (e.g. "62 g").
class PieSlice {
  final String label;
  final double value;
  final Color color;
  final String? detail;
  const PieSlice({
    required this.label,
    required this.value,
    required this.color,
    this.detail,
  });
}

// Same colours as the plate on the Today screen (see theme/app_theme.dart).
const _proteinColor = AppColors.protein;
const _carbsColor = AppColors.carbs;
const _fatColor = AppColors.fat;

const _mealColors = <MealType, Color>{
  MealType.breakfast: AppColors.breakfast,
  MealType.lunch: AppColors.lunch,
  MealType.dinner: AppColors.dinner,
  MealType.snack: AppColors.snack,
};

String _grams(double g) => '${g.round()} g';

/// Protein / carbs / fat as shares of ENERGY (protein 4, carbs 4, fat 9 kcal
/// per gram), which is the usual way a macro pie is drawn. The legend shows
/// the grams. Slices are left out when a macro is zero.
List<PieSlice> macroSlices(Nutrients n) => [
      PieSlice(
          label: 'Protein',
          value: n.proteinG * 4,
          color: _proteinColor,
          detail: _grams(n.proteinG)),
      PieSlice(
          label: 'Carbs',
          value: n.carbsG * 4,
          color: _carbsColor,
          detail: _grams(n.carbsG)),
      PieSlice(
          label: 'Fat',
          value: n.fatG * 9,
          color: _fatColor,
          detail: _grams(n.fatG)),
    ].where((s) => s.value > 0).toList();

/// Calories per meal type (breakfast, lunch, dinner, snack).
List<PieSlice> mealSlices(Map<MealType, double> caloriesByMeal) => [
      for (final type in MealType.values)
        if ((caloriesByMeal[type] ?? 0) > 0)
          PieSlice(
            label: type.label,
            value: caloriesByMeal[type]!,
            color: _mealColors[type]!,
            detail: '${caloriesByMeal[type]!.round()} kcal',
          ),
    ];

/// Donut chart with a legend. Draws a grey ring when there is no data.
class DonutChart extends StatelessWidget {
  const DonutChart({
    super.key,
    required this.slices,
    this.centerTop = '',
    this.centerBottom = '',
    this.size = 140,
  });

  final List<PieSlice> slices;
  final String centerTop;
  final String centerBottom;
  final double size;

  @override
  Widget build(BuildContext context) {
    final total = slices.fold<double>(0, (sum, s) => sum + s.value);
    final textTheme = Theme.of(context).textTheme;
    final emptyColor = Theme.of(context).colorScheme.surfaceContainerHighest;

    return Row(
      children: [
        SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _DonutPainter(slices, total, emptyColor),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (centerTop.isNotEmpty)
                    Text(centerTop, style: textTheme.titleMedium),
                  if (centerBottom.isNotEmpty)
                    Text(centerBottom, style: textTheme.bodySmall),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: total == 0
              ? Text('No data yet', style: textTheme.bodyMedium)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final s in slices)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: [
                            Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                  color: s.color, shape: BoxShape.circle),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                s.detail == null
                                    ? s.label
                                    : '${s.label} · ${s.detail}',
                                style: textTheme.bodyMedium,
                              ),
                            ),
                            Text('${(s.value / total * 100).round()}%',
                                style: textTheme.bodyMedium
                                    ?.copyWith(fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.slices, this.total, this.emptyColor);

  final List<PieSlice> slices;
  final double total;
  final Color emptyColor;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.shortestSide * 0.22;
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2,
        size.width - stroke, size.height - stroke);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;

    if (total <= 0) {
      paint.color = emptyColor;
      canvas.drawArc(rect, 0, 2 * math.pi, false, paint);
      return;
    }

    var start = -math.pi / 2; // 12 o'clock
    for (final s in slices) {
      final sweep = s.value / total * 2 * math.pi;
      paint.color = s.color;
      canvas.drawArc(rect, start, sweep, false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.slices != slices || old.total != total || old.emptyColor != emptyColor;
}

/// "Where do my calories come from": protein / carbs / fat.
class MacroDonut extends StatelessWidget {
  const MacroDonut({super.key, required this.nutrients});
  final Nutrients nutrients;

  @override
  Widget build(BuildContext context) => DonutChart(
        slices: macroSlices(nutrients),
        centerTop: '${nutrients.calories.round()}',
        centerBottom: 'kcal',
      );
}

/// Calories per meal type.
class MealDonut extends StatelessWidget {
  const MealDonut({super.key, required this.caloriesByMeal});
  final Map<MealType, double> caloriesByMeal;

  @override
  Widget build(BuildContext context) {
    final total = caloriesByMeal.values.fold<double>(0, (a, b) => a + b);
    return DonutChart(
      slices: mealSlices(caloriesByMeal),
      centerTop: '${total.round()}',
      centerBottom: 'kcal',
    );
  }
}
