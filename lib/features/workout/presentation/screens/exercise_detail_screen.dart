import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/gradient_button.dart';
import '../../domain/entities/workout_exercise.dart';
import '../providers/exercise_catalog_provider.dart';
import '../providers/push_up_tracker_controller.dart';
import '../widgets/exercise_visuals.dart';

/// Detailed guide for an exercise with step-by-step instructions, common
/// mistakes, FormAI camera checks, and a button to launch `/pose`.
class ExerciseDetailScreen extends ConsumerWidget {
  const ExerciseDetailScreen({required this.exercise, super.key});

  final WorkoutExercise exercise;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final info = ref.watch(exerciseInfoProvider(exercise));
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final difficultyColor = ExerciseVisuals.difficultyColor(
      info.difficulty,
      colorScheme,
    );

    return Scaffold(
      appBar: AppBar(title: Text(info.name)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          AppSpacing.s16,
          AppSpacing.screenHorizontal,
          AppSpacing.s32,
        ),
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainer,
              borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
              border: Border.all(
                color: colorScheme.outline.withValues(alpha: 0.6),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHigh,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        ExerciseVisuals.iconFor(info.exercise),
                        size: 26,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            info.name,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            info.tagline,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Chip(
                      avatar: Icon(
                        Icons.signal_cellular_alt,
                        size: 16,
                        color: difficultyColor,
                      ),
                      label: Text(info.difficulty.label),
                      visualDensity: VisualDensity.compact,
                    ),
                    Chip(
                      avatar: const Icon(
                        Icons.local_fire_department_outlined,
                        size: 16,
                      ),
                      label: Text(
                        '~${info.estimatedCaloriesPerMinute} kcal/min',
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                    for (final muscle in info.targetMuscles)
                      Chip(
                        label: Text(muscle),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            info.description,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
          _SectionTitle(
            icon: Icons.format_list_numbered,
            title: 'How to perform',
            color: colorScheme.primary,
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < info.steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 12,
                    backgroundColor: colorScheme.primaryContainer,
                    foregroundColor: colorScheme.onPrimaryContainer,
                    child: Text(
                      '${i + 1}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      info.steps[i],
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),
          const _SectionTitle(
            icon: Icons.warning_amber_rounded,
            title: 'Common mistakes',
            color: Colors.orange,
          ),
          const SizedBox(height: 10),
          for (final mistake in info.commonMistakes)
            _BulletItem(
              icon: Icons.close,
              color: Colors.orange,
              text: mistake,
            ),
          const SizedBox(height: 16),
          _SectionTitle(
            icon: Icons.videocam_outlined,
            title: 'What Kinetiq checks',
            color: colorScheme.primary,
          ),
          const SizedBox(height: 10),
          for (final check in info.formChecks)
            _BulletItem(
              icon: Icons.check_circle_outline,
              color: colorScheme.primary,
              text: check,
            ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.tips_and_updates_outlined,
                        color: colorScheme.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Camera Setup & Thresholds',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tracked joints: ${info.trackedJoints}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Thresholds: ${info.thresholdText}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(info.cameraTip, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            AppSpacing.s8,
            AppSpacing.screenHorizontal,
            AppSpacing.s16,
          ),
          child: GradientButton(
            onPressed: () {
              ref.read(selectedExerciseProvider.notifier).select(exercise);
              context.pushNamed(AppRoutes.poseName);
            },
            icon: Icons.videocam_rounded,
            label: 'Start with Camera',
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.icon,
    required this.title,
    required this.color,
  });

  final IconData icon;
  final String title;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(width: 8),
        Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

class _BulletItem extends StatelessWidget {
  const _BulletItem({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
