import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/history_summary.dart';

/// Displays best single-session records across Squat, Push-up, and Plank.
class PersonalBestsCard extends StatelessWidget {
  const PersonalBestsCard({
    required this.bests,
    this.emptyHint,
    super.key,
  });

  final PersonalBests bests;
  final String? emptyHint;

  String _formatPlank(int totalSeconds) {
    if (totalSeconds <= 0) return '-';
    final mm = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final ss = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final isEmpty =
        bests.maxSquats == 0 &&
        bests.maxPushUps == 0 &&
        bests.longestPlankSeconds == 0 &&
        bests.maxLunges == 0 &&
        bests.maxJumpingJacks == 0 &&
        bests.maxHighKnees == 0 &&
        bests.maxMountainClimbers == 0;

    return Card(
      key: const ValueKey('history-personal-bests'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.emoji_events_outlined,
                  size: 20,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Personal Bests',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _BestTile(
                    label: 'Max Squats',
                    value: bests.maxSquats > 0 ? '${bests.maxSquats}' : '-',
                    valueKey: const ValueKey('pb-squats'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _BestTile(
                    label: 'Max Push-ups',
                    value: bests.maxPushUps > 0 ? '${bests.maxPushUps}' : '-',
                    valueKey: const ValueKey('pb-pushups'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _BestTile(
                    label: 'Longest Plank',
                    value: _formatPlank(bests.longestPlankSeconds),
                    valueKey: const ValueKey('pb-plank'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _BestTile(
                    label: 'Max Lunges',
                    value: bests.maxLunges > 0 ? '${bests.maxLunges}' : '-',
                    valueKey: const ValueKey('pb-lunges'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _BestTile(
                    label: 'Max Jumping Jacks',
                    value: bests.maxJumpingJacks > 0
                        ? '${bests.maxJumpingJacks}'
                        : '-',
                    valueKey: const ValueKey('pb-jumping-jacks'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _BestTile(
                    label: 'Max High Knees',
                    value: bests.maxHighKnees > 0
                        ? '${bests.maxHighKnees}'
                        : '-',
                    valueKey: const ValueKey('pb-high-knees'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _BestTile(
                    label: 'Max Climbers',
                    value: bests.maxMountainClimbers > 0
                        ? '${bests.maxMountainClimbers}'
                        : '-',
                    valueKey: const ValueKey('pb-mountain-climbers'),
                  ),
                ),
                const SizedBox(width: 8),
                const Spacer(),
              ],
            ),
            if (isEmpty && emptyHint != null) ...[
              const SizedBox(height: 12),
              Text(emptyHint!, style: theme.textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}

class _BestTile extends StatelessWidget {
  const _BestTile({
    required this.label,
    required this.value,
    required this.valueKey,
  });

  final String label;
  final String value;
  final Key valueKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            value,
            key: valueKey,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: colorScheme.primary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
