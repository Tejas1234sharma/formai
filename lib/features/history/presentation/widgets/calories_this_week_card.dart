import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/motion.dart';
import '../../../profile/domain/usecases/calorie_calculator.dart';

/// Displays total calories burned across the last 7 days with smooth count-up.
class CaloriesThisWeekCard extends StatelessWidget {
  const CaloriesThisWeekCard({
    required this.weeklyCalories,
    this.hasEstimated = false,
    super.key,
  });

  final double? weeklyCalories;
  final bool hasEstimated;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final valueStyle = theme.textTheme.headlineMedium?.copyWith(
      fontWeight: FontWeight.w800,
      letterSpacing: -0.8,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.local_fire_department_outlined,
              color: AppColors.accent,
              size: 22,
            ),
            const SizedBox(height: 10),
            if (weeklyCalories == null)
              Text(
                '-',
                key: const ValueKey('history-weekly-calories'),
                style: valueStyle,
              )
            else
              AnimatedCountText(
                value: weeklyCalories!,
                textKey: const ValueKey('history-weekly-calories'),
                formatter: (v) =>
                    CalorieCalculator.format(v, estimated: hasEstimated),
                style: valueStyle,
              ),
            const SizedBox(height: 2),
            Text(
              'Calories this week',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            if (hasEstimated && weeklyCalories != null) ...[
              const SizedBox(height: 4),
              Text(
                'Includes est. (70 kg)',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
