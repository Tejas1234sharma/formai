import 'package:material_ui/material_ui.dart';

/// Compact flame icon + current streak day counter shown in app bars.
class StreakBadge extends StatelessWidget {
  const StreakBadge({required this.streakDays, super.key});

  final int streakDays;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isActive = streakDays > 0;
    final fgColor = isActive
        ? Colors.deepOrange
        : theme.colorScheme.onSurfaceVariant;
    final bgColor = isActive
        ? Colors.deepOrange.withValues(alpha: 0.14)
        : theme.colorScheme.surfaceContainerHighest;

    return Tooltip(
      message: '$streakDays day workout streak',
      child: Container(
        key: const ValueKey('streak-badge'),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.local_fire_department, size: 18, color: fgColor),
            const SizedBox(width: 4),
            Text(
              '$streakDays',
              key: const ValueKey('streak-badge-count'),
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: fgColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
