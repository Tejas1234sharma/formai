import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../profile/domain/usecases/calorie_calculator.dart';
import '../../../workout/domain/entities/workout_exercise.dart';
import '../../domain/entities/workout_session_record.dart';
import '../providers/history_providers.dart';
import '../widgets/calories_this_week_card.dart';
import '../widgets/history_summary_cards.dart';
import '../widgets/monthly_workouts_chart.dart';
import '../widgets/personal_bests_card.dart';
import '../widgets/streak_badge.dart';
import '../widgets/weekly_workouts_chart.dart';

/// Displays locally stored workout history, summary stats, and a weekly chart.
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(historySummaryProvider);
    final streak = ref.watch(streakSummaryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('History'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(child: StreakBadge(streakDays: streak.currentStreak)),
          ),
        ],
      ),
      body: summaryAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Could not load your workout history right now. Please try again.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (summary) {
          if (summary.totalWorkouts == 0) {
            return const _EmptyHistoryView();
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.s16,
              AppSpacing.screenHorizontal,
              AppSpacing.s32,
            ),
            children: [
              HistorySummaryCards(summary: summary),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final caloriesCard = CaloriesThisWeekCard(
                    weeklyCalories: summary.weeklyCalories,
                    hasEstimated: summary.hasEstimatedWeeklyCalories,
                  );
                  final chart = WeeklyWorkoutsChart(
                    weeklyCounts: summary.weeklyCounts,
                  );
                  if (constraints.maxWidth >= 560) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 3, child: chart),
                        const SizedBox(width: 12),
                        Expanded(flex: 2, child: caloriesCard),
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      caloriesCard,
                      const SizedBox(height: 12),
                      chart,
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              MonthlyWorkoutsChart(
                monthlyWeeklyCounts: summary.monthlyWeeklyCounts,
              ),
              const SizedBox(height: 16),
              PersonalBestsCard(bests: summary.personalBests),
              const SizedBox(height: 24),
              for (final group in summary.groupedByDay) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    _formatDayHeader(group.day),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                for (final session in group.sessions) ...[
                  _SessionTile(
                    session: session,
                    onDelete: () => unawaited(
                      ref
                          .read(workoutHistoryRepositoryProvider)
                          .deleteSession(session.id),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                const SizedBox(height: 12),
              ],
            ],
          );
        },
      ),
    );
  }

  String _formatDayHeader(DateTime day) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = DateTime(now.year, now.month, now.day - 1);

    if (day == today) return 'Today';
    if (day == yesterday) return 'Yesterday';
    return DateFormat('EEE, MMM d').format(day);
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({required this.session, required this.onDelete});

  final WorkoutSessionRecord session;
  final VoidCallback onDelete;

  IconData _exerciseIcon(WorkoutSessionRecord session) {
    if (session.isCustomExercise) {
      return session.plankDuration > Duration.zero
          ? Icons.timer_outlined
          : Icons.fitness_center;
    }
    return switch (session.exercise) {
      WorkoutExercise.squat => Icons.accessibility_new,
      WorkoutExercise.pushUp => Icons.fitness_center,
      WorkoutExercise.plank => Icons.timer_outlined,
      WorkoutExercise.lunges => Icons.directions_walk,
      WorkoutExercise.jumpingJacks => Icons.bolt_rounded,
      WorkoutExercise.highKnees => Icons.directions_run_rounded,
      WorkoutExercise.mountainClimbers => Icons.terrain_rounded,
    };
  }

  String _formatDuration(Duration duration) {
    final totalSeconds = duration.inSeconds;
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final timeText = DateFormat.jm().format(session.endedAt.toLocal());
    final isHoldMetric =
        session.isPlank ||
        (session.isCustomExercise &&
            session.reps == 0 &&
            session.plankDuration > Duration.zero);
    final metricText = isHoldMetric
        ? '${_formatDuration(session.plankDuration)} hold'
        : '${session.reps} ${session.reps == 1 ? 'rep' : 'reps'}';
    final durationText = _formatDuration(session.sessionDuration);
    final caloriesText = CalorieCalculator.format(
      session.caloriesBurned,
      estimated: session.caloriesEstimated,
    );

    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: colorScheme.primaryContainer,
          foregroundColor: colorScheme.onPrimaryContainer,
          child: Icon(_exerciseIcon(session)),
        ),
        title: Text(
          session.displayExerciseName,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text('$timeText · Session $durationText · $caloriesText'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              metricText,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: colorScheme.primary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            IconButton(
              onPressed: onDelete,
              tooltip: 'Delete session',
              icon: const Icon(Icons.delete_outline, size: 20),
              color: colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyHistoryView extends StatelessWidget {
  const _EmptyHistoryView();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.history_rounded,
              size: 40,
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
            ),
            const SizedBox(height: 12),
            Text(
              'No workouts yet',
              style: theme.textTheme.titleMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
