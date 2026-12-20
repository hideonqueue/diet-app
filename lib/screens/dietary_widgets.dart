import 'package:material_ui/material_ui.dart';

import '../services/dietary_checker.dart';
import '../theme/app_theme.dart';

/// Red for foods to avoid, orange for health cautions.
Color warningColor(BuildContext context, WarningLevel level) =>
    level == WarningLevel.avoid
        ? Theme.of(context).colorScheme.error
        : AppColors.teh;

/// A small icon for food lists. Empty when there is nothing to say.
class FoodWarningIcon extends StatelessWidget {
  const FoodWarningIcon({super.key, required this.warnings});

  final List<FoodWarning> warnings;

  @override
  Widget build(BuildContext context) {
    if (warnings.isEmpty) return const SizedBox.shrink();
    final level = warnings.first.level;
    return Tooltip(
      message: warnings.join('\n'),
      child: Icon(
        level == WarningLevel.avoid ? Icons.block : Icons.warning_amber_rounded,
        size: 20,
        color: warningColor(context, level),
      ),
    );
  }
}

/// The warnings as one line of coloured text, for list subtitles.
class FoodWarningText extends StatelessWidget {
  const FoodWarningText({super.key, required this.warnings});

  final List<FoodWarning> warnings;

  @override
  Widget build(BuildContext context) {
    if (warnings.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Text(
        warnings.join(' · '),
        style: TextStyle(
          color: warningColor(context, warnings.first.level),
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}

/// A coloured box listing the warnings, for result cards.
class FoodWarningBox extends StatelessWidget {
  const FoodWarningBox({super.key, required this.warnings});

  final List<FoodWarning> warnings;

  @override
  Widget build(BuildContext context) {
    if (warnings.isEmpty) return const SizedBox.shrink();
    final color = warningColor(context, warnings.first.level);
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final w in warnings)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    w.level == WarningLevel.avoid
                        ? Icons.block
                        : Icons.warning_amber_rounded,
                    size: 18,
                    color: warningColor(context, w.level),
                  ),
                  const SizedBox(width: 6),
                  Expanded(child: Text(w.reason)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Asks the user to confirm before logging or planning a food that clashes
/// with their allergies or diet. Returns true straight away when there is
/// no such clash.
Future<bool> confirmFoodWarnings(
  BuildContext context,
  String foodName,
  List<FoodWarning> warnings, {
  String action = 'Add anyway',
}) async {
  final avoid = warnings.where((w) => w.level == WarningLevel.avoid).toList();
  if (avoid.isEmpty) return true;
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: Icon(Icons.warning_amber_rounded,
          color: Theme.of(dialogContext).colorScheme.error, size: 36),
      title: Text('$foodName may not be safe for you'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FoodWarningBox(warnings: avoid),
          const SizedBox(height: 12),
          const Text(
            'Recipes differ between stalls. If you have a serious allergy, '
            'always check with the stall before eating.',
            style: TextStyle(fontSize: 12),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(action),
        ),
      ],
    ),
  );
  return ok ?? false;
}
