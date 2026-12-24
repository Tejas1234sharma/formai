import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';

/// Minimalist flame icon + current streak day counter.
class StreakBadge extends StatelessWidget {
  const StreakBadge({required this.streakDays, super.key});

  final int streakDays;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isActive = streakDays > 0;
    final color = isActive
        ? AppColors.accent
        : theme.colorScheme.onSurfaceVariant;

    return Tooltip(
      message: '$streakDays day workout streak',
      child: Container(
        key: const ValueKey('streak-badge'),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.local_fire_department, size: 15, color: color),
            const SizedBox(width: 4),
            Text(
              '$streakDays',
              key: const ValueKey('streak-badge-count'),
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
