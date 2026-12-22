import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../history/presentation/providers/history_providers.dart';
import '../../../history/presentation/widgets/streak_badge.dart';
import '../../../schedule/presentation/widgets/todays_workout_card.dart';
import '../providers/exercise_catalog_provider.dart';
import '../widgets/exercise_card.dart';

/// Workout tab home screen displaying Today's Workout and the exercise library.
class WorkoutHomeScreen extends ConsumerWidget {
  const WorkoutHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exercises = ref.watch(exerciseCatalogProvider);
    final streak = ref.watch(streakSummaryProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('FormAI'),
        actions: [
          Center(child: StreakBadge(streakDays: streak.currentStreak)),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Weekly schedule',
            onPressed: () => context.pushNamed(AppRoutes.scheduleName),
            icon: const Icon(Icons.calendar_month_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const TodaysWorkoutCard(),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.videocam_outlined,
                  size: 32,
                  color: colorScheme.onPrimaryContainer,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AI Form Coaching',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Choose an exercise to review form tips and start live tracking on-device.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onPrimaryContainer.withValues(
                            alpha: 0.85,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Exercise Library',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          for (final info in exercises) ...[
            ExerciseCard(
              info: info,
              onTap: () => context.pushNamed(
                AppRoutes.exerciseDetailName,
                pathParameters: {'exercise': info.exercise.name},
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}
