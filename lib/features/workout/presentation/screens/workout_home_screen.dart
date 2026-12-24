import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../history/presentation/providers/history_providers.dart';
import '../../../history/presentation/widgets/streak_badge.dart';
import '../../../schedule/presentation/widgets/todays_workout_card.dart';
import '../providers/exercise_catalog_provider.dart';
import '../widgets/exercise_card.dart';

/// Home tab displaying streak, today's plan, coaching intro, and exercises.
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
        title: const Text('Kinetiq'),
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
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          AppSpacing.s16,
          AppSpacing.screenHorizontal,
          AppSpacing.s32,
        ),
        children: [
          const TodaysWorkoutCard(),
          const SizedBox(height: AppSpacing.s16),
          Container(
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.videocam_outlined,
                  size: 26,
                  color: AppColors.accent,
                ),
                const SizedBox(width: AppSpacing.s16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AI Form Coaching',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'On-device tracking with live posture feedback and voice cues.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s32),
          Text(
            'Exercise Library',
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 2),
          Text(
            'Tap any movement to review form cues',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.s16),
          for (final info in exercises) ...[
            ExerciseCard(
              info: info,
              onTap: () => context.pushNamed(
                AppRoutes.exerciseDetailName,
                pathParameters: {'exercise': info.exercise.name},
              ),
            ),
            const SizedBox(height: AppSpacing.s16),
          ],
        ],
      ),
    );
  }
}
