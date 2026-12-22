import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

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
            padding: const EdgeInsets.all(16),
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

  IconData _exerciseIcon(WorkoutExercise exercise) {
    return switch (exercise) {
      WorkoutExercise.squat => Icons.accessibility_new,
      WorkoutExercise.pushUp => Icons.fitness_center,
      WorkoutExercise.plank => Icons.timer_outlined,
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
    final metricText = session.isPlank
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
          child: Icon(_exerciseIcon(session.exercise)),
        ),
        title: Text(
          session.exercise.label,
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
              Icons.history,
              size: 64,
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'No workouts yet',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Complete a squat, push-up, or plank session and tap Finish to save it here.',
              style: theme.textTheme.bodyMedium?.copyWith(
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
