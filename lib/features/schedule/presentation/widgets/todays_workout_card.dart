import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../workout/presentation/providers/push_up_tracker_controller.dart';
import '../../../workout/presentation/widgets/exercise_visuals.dart';
import '../../domain/entities/scheduled_workout.dart';
import '../providers/schedule_providers.dart';
import 'day_schedule_edit_sheet.dart';

/// Home/Workout tab card summarizing today's scheduled workout and completion.
class TodaysWorkoutCard extends ConsumerWidget {
  const TodaysWorkoutCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(scheduleTodayProvider);
    final planAsync = ref.watch(todayPlanProvider);
    final isCompleted = ref.watch(todayCompletedProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final plan = planAsync.value;
    final dayLabel = ScheduledWorkout.fullNameFor(today.weekday);

    if (plan == null) {
      return Card(
        key: const ValueKey('today-card-unplanned'),
        margin: EdgeInsets.zero,
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.65),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: colorScheme.secondaryContainer,
                foregroundColor: colorScheme.onSecondaryContainer,
                child: const Icon(Icons.calendar_today_outlined),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Today's Workout",
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Not planned yet',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton.tonal(
                onPressed: () => showDayScheduleEditSheet(
                  context,
                  weekday: today.weekday,
                ),
                child: const Text('Plan Today'),
              ),
            ],
          ),
        ),
      );
    }

    if (plan.isRest) {
      return Card(
        key: const ValueKey('today-card-rest'),
        margin: EdgeInsets.zero,
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.65),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: colorScheme.tertiaryContainer,
                foregroundColor: colorScheme.onTertiaryContainer,
                child: const Icon(Icons.self_improvement),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Today's Workout · $dayLabel",
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Rest day',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => showDayScheduleEditSheet(
                  context,
                  weekday: today.weekday,
                  existing: plan,
                ),
                child: const Text('Edit'),
              ),
            ],
          ),
        ),
      );
    }

    final exercise = plan.toWorkoutExercise()!;
    final targetText = plan.formattedTarget;
    final reminderText = plan.formattedReminderTime;
    final subtitleParts = [
      if (targetText.isNotEmpty) 'Goal: $targetText',
      ?reminderText,
    ];

    return Card(
      key: ValueKey(isCompleted ? 'today-card-completed' : 'today-card-planned'),
      margin: EdgeInsets.zero,
      color: isCompleted
          ? colorScheme.primaryContainer.withValues(alpha: 0.7)
          : colorScheme.primaryContainer.withValues(alpha: 0.45),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  "Today's Workout · $dayLabel",
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                if (isCompleted)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check,
                          size: 14,
                          color: colorScheme.onPrimary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Completed',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.onPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: colorScheme.primary,
                  foregroundColor: colorScheme.onPrimary,
                  child: Icon(ExerciseVisuals.iconFor(exercise)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        plan.type.label,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onPrimaryContainer,
                        ),
                      ),
                      if (subtitleParts.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitleParts.join(' · '),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onPrimaryContainer.withValues(
                              alpha: 0.85,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                FilledButton(
                  onPressed: () {
                    ref
                        .read(selectedExerciseProvider.notifier)
                        .select(exercise);
                    context.pushNamed(AppRoutes.poseName);
                  },
                  child: const Text('Start'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
