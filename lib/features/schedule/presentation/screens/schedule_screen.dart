import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/motion.dart';
import '../../../workout/presentation/widgets/exercise_visuals.dart';
import '../../domain/entities/scheduled_workout.dart';
import '../providers/schedule_providers.dart';
import '../widgets/day_schedule_edit_sheet.dart';

/// Weekly schedule screen displaying 7 day cards (Mon–Sun).
class ScheduleScreen extends ConsumerWidget {
  const ScheduleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(scheduleTodayProvider);
    final weekAsync = ref.watch(weekScheduleProvider);
    final completedDays = ref.watch(completedWeekdaysProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Weekly Schedule')),
      body: weekAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Could not load your workout schedule right now. Please try again.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (weekPlan) {
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.s16,
              AppSpacing.screenHorizontal,
              AppSpacing.s32,
            ),
            itemCount: 7,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final weekday = index + 1;
              final plan = weekPlan[weekday];
              final isToday = weekday == today.weekday;
              final isCompleted = completedDays.contains(weekday);

              return _DayScheduleCard(
                weekday: weekday,
                plan: plan,
                isToday: isToday,
                isCompleted: isCompleted,
                onTap: () => showDayScheduleEditSheet(
                  context,
                  weekday: weekday,
                  existing: plan,
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _DayScheduleCard extends StatelessWidget {
  const _DayScheduleCard({
    required this.weekday,
    required this.plan,
    required this.isToday,
    required this.isCompleted,
    required this.onTap,
  });

  final int weekday;
  final ScheduledWorkout? plan;
  final bool isToday;
  final bool isCompleted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final dayShort = ScheduledWorkout.shortNameFor(weekday);
    final dayFull = ScheduledWorkout.fullNameFor(weekday);

    final String title;
    final String? subtitle;
    final IconData icon;
    final Color iconBg;
    final Color iconFg;

    if (plan == null) {
      title = 'Not planned';
      subtitle = 'Tap to plan this day';
      icon = Icons.add_circle_outline;
      iconBg = colorScheme.surfaceContainerHighest;
      iconFg = colorScheme.onSurfaceVariant;
    } else if (plan!.isRest) {
      title = 'Rest day';
      subtitle = 'Recovery day';
      icon = Icons.self_improvement;
      iconBg = colorScheme.tertiaryContainer;
      iconFg = colorScheme.onTertiaryContainer;
    } else {
      title = plan!.type.label;
      final parts = [
        if (plan!.formattedTarget.isNotEmpty) plan!.formattedTarget,
        if (plan!.formattedReminderTime != null) plan!.formattedReminderTime!,
      ];
      subtitle = parts.isEmpty ? null : parts.join(' · ');
      icon = ExerciseVisuals.iconFor(plan!.toWorkoutExercise()!);
      iconBg = colorScheme.primaryContainer;
      iconFg = colorScheme.onPrimaryContainer;
    }

    return PressScale(
      pressedScale: 0.98,
      child: Card(
        key: ValueKey('schedule-day-$weekday'),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          side: isToday
              ? BorderSide(color: colorScheme.onSurface, width: 1.5)
              : BorderSide(color: colorScheme.outline, width: 1),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            child: Row(
              children: [
                SizedBox(
                  width: 48,
                  child: Column(
                    children: [
                      Text(
                        dayShort,
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: isToday
                              ? colorScheme.primary
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (isToday) ...[
                        const SizedBox(height: 2),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.primary,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Today',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.onPrimary,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                CircleAvatar(
                  backgroundColor: iconBg,
                  foregroundColor: iconFg,
                  child: Icon(icon, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        semanticsLabel: '$dayFull $title',
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (isCompleted)
                  Icon(
                    Icons.check_circle,
                    key: ValueKey('schedule-completed-$weekday'),
                    color: colorScheme.primary,
                  )
                else
                  Icon(
                    Icons.chevron_right,
                    color: colorScheme.onSurfaceVariant,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
