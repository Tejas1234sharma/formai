import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/motion.dart';
import '../../domain/entities/history_summary.dart';

/// Compact summary row showing total workouts and total reps with smooth
/// count-up animation on load.
class HistorySummaryCards extends StatelessWidget {
  const HistorySummaryCards({required this.summary, super.key});

  final HistorySummary summary;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _SummaryStatCard(
            icon: Icons.fitness_center,
            label: 'Total Workouts',
            value: summary.totalWorkouts,
            valueKey: const ValueKey('history-total-workouts'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _SummaryStatCard(
            icon: Icons.repeat,
            label: 'Total Reps',
            value: summary.totalReps,
            valueKey: const ValueKey('history-total-reps'),
          ),
        ),
      ],
    );
  }
}

class _SummaryStatCard extends StatelessWidget {
  const _SummaryStatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.valueKey,
  });

  final IconData icon;
  final String label;
  final int value;
  final Key valueKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: colorScheme.onSurfaceVariant, size: 22),
            const SizedBox(height: 10),
            AnimatedCountText(
              value: value.toDouble(),
              textKey: valueKey,
              formatter: (v) => '${v.round()}',
              style: theme.textTheme.headlineLarge?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -1.0,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
