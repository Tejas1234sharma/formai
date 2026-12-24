import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/motion.dart';
import '../../../history/domain/entities/history_summary.dart';
import '../../../history/presentation/providers/history_providers.dart';
import '../../../history/presentation/widgets/personal_bests_card.dart';
import '../../../history/presentation/widgets/streak_badge.dart';
import '../../../history/presentation/widgets/weekly_workouts_chart.dart';
import '../../../profile/presentation/providers/profile_providers.dart';
import '../../../profile/presentation/providers/weekly_goal_provider.dart';
import '../../../schedule/presentation/widgets/todays_workout_card.dart';
import '../widgets/activity_ring_card.dart';
import '../widgets/quick_start_row.dart';

/// Kinetiq V2 Home Dashboard tab.
class WorkoutHomeScreen extends ConsumerWidget {
  const WorkoutHomeScreen({super.key});

  static String greetingFor(DateTime now) {
    final hour = now.hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  static List<DailyWorkoutCount> _emptyWeeklyCounts(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    return [
      for (var offset = 6; offset >= 0; offset--)
        DailyWorkoutCount(
          date: DateTime(today.year, today.month, today.day - offset),
          count: 0,
        ),
    ];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(historySummaryProvider);
    final profileAsync = ref.watch(userProfileProvider);
    final weeklyGoal = ref.watch(weeklyGoalControllerProvider);
    final theme = Theme.of(context);

    final now = DateTime.now();
    final rawName = profileAsync.value?.name.trim() ?? '';
    final displayName = rawName.isEmpty ? 'Athlete' : rawName;

    final summary = summaryAsync.value;
    final streakCount = summary?.streak.currentStreak ?? 0;
    final isEmptyHistory = (summary?.totalWorkouts ?? 0) == 0;
    final weeklyCounts = summary?.weeklyCounts ?? _emptyWeeklyCounts(now);
    final bests =
        summary?.personalBests ??
        const PersonalBests(
          maxSquats: 0,
          maxPushUps: 0,
          longestPlankSeconds: 0,
        );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            AppSpacing.s24,
            AppSpacing.screenHorizontal,
            AppSpacing.s32,
          ),
          children: [
            // 1. Header: greeting + user name + streak badge + schedule icon
            StaggeredFadeSlide(
              index: 0,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          greetingFor(now),
                          key: const ValueKey('home-greeting'),
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          displayName,
                          key: const ValueKey('home-user-name'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.headlineLarge,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  StreakBadge(streakDays: streakCount),
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Weekly schedule',
                    onPressed: () => context.pushNamed(AppRoutes.scheduleName),
                    icon: const Icon(Icons.calendar_month_outlined),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s24),

            // 2. Activity Ring Card
            StaggeredFadeSlide(
              index: 1,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SectionHeader(
                    title: 'Activity',
                    subtitle: 'Your weekly workout goal and stats',
                  ),
                  const SizedBox(height: 12),
                  ActivityRingCard(
                    workoutsDone: summary?.weeklyWorkoutsCount ?? 0,
                    weeklyGoal: weeklyGoal,
                    weeklyCalories: summary?.weeklyCalories,
                    hasEstimatedCalories:
                        summary?.hasEstimatedWeeklyCalories ?? false,
                    weeklyActiveMinutes: summary?.weeklyActiveMinutes ?? 0,
                    weeklyReps: summary?.weeklyReps ?? 0,
                    isEmptyHistory: isEmptyHistory,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s24),

            // 3. Today's Workout Card (from schedule)
            const StaggeredFadeSlide(
              index: 2,
              child: TodaysWorkoutCard(),
            ),
            const SizedBox(height: AppSpacing.s24),

            // 4. Quick Start horizontal chips
            const StaggeredFadeSlide(
              index: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionHeader(
                    title: 'Quick Start',
                    subtitle: 'Open camera straight into an exercise',
                  ),
                  SizedBox(height: 12),
                  QuickStartRow(),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s24),

            // 5. Minimal Weekly Chart
            StaggeredFadeSlide(
              index: 4,
              child: WeeklyWorkoutsChart(
                weeklyCounts: weeklyCounts,
                emptyHint:
                    'Complete your first workout to light up the week.',
              ),
            ),
            const SizedBox(height: AppSpacing.s24),

            // 6. Personal Bests
            StaggeredFadeSlide(
              index: 5,
              child: PersonalBestsCard(
                bests: bests,
                emptyHint: 'Log a session to set your personal bests.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.titleLarge),
        const SizedBox(height: 2),
        Text(subtitle, style: theme.textTheme.bodySmall),
      ],
    );
  }
}
