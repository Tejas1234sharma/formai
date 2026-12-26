import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/gradient_button.dart';
import '../../domain/entities/exercise_info.dart';
import '../providers/favorite_exercises_provider.dart';
import '../providers/push_up_tracker_controller.dart';
import '../widgets/exercise_video_card.dart';
import '../widgets/exercise_visuals.dart';

/// Detailed minimalist guide for any exercise in the 36-exercise catalog.
///
/// Camera-tracked exercises (`Squat`, `Push-up`, `Plank`) launch `/pose`; all
/// other exercises launch the guided timer screen.
class ExerciseDetailScreen extends ConsumerWidget {
  const ExerciseDetailScreen({required this.info, super.key});

  final ExerciseInfo info;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorites = ref.watch(favoriteExercisesProvider);
    final isFavorite = favorites.contains(info.id);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(info.name),
        actions: [
          IconButton(
            tooltip: isFavorite ? 'Remove favorite' : 'Add to favorites',
            onPressed: () =>
                ref.read(favoriteExercisesProvider.notifier).toggle(info.id),
            icon: Icon(
              isFavorite ? Icons.favorite_rounded : Icons.favorite_border,
              color: isFavorite ? AppColors.accent : colorScheme.onSurface,
            ),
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
          // 16:9 Demo Video Guide / Coming soon fallback
          ExerciseVideoCard(info: info),
          const SizedBox(height: AppSpacing.s16),

          // Header card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.cardPadding),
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
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          ExerciseVisuals.iconForInfo(info),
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
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.6,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              info.tagline,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s16),
                  const Divider(),
                  const SizedBox(height: 12),
                  _InfoRow(label: 'Category', value: info.category.label),
                  const SizedBox(height: 8),
                  _InfoRow(label: 'Difficulty', value: info.difficulty.label),
                  const SizedBox(height: 8),
                  _InfoRow(label: 'Equipment', value: info.equipment.label),
                  const SizedBox(height: 8),
                  _InfoRow(
                    label: 'Default plan',
                    value: '${info.defaultPrescription} · ${info.defaultRestSeconds}s rest',
                  ),
                  const SizedBox(height: 8),
                  _InfoRow(
                    label: 'Calories',
                    value: '~${info.estimatedCaloriesPerMinute} kcal/min (MET ${info.met})',
                  ),
                  const SizedBox(height: 8),
                  _InfoRow(
                    label: 'Muscles',
                    value: info.targetMuscles.join(', '),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s16),
          Text(
            info.description,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.s24),

          // Steps
          const _SectionTitle(
            icon: Icons.format_list_numbered,
            title: 'How to perform',
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < info.steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHigh,
                      shape: BoxShape.circle,
                    ),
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
          const SizedBox(height: AppSpacing.s16),

          // Common mistakes
          const _SectionTitle(
            icon: Icons.warning_amber_rounded,
            title: 'Common mistakes',
          ),
          const SizedBox(height: 10),
          for (final mistake in info.commonMistakes)
            _BulletItem(
              icon: Icons.close,
              color: AppColors.accent,
              text: mistake,
            ),
          const SizedBox(height: AppSpacing.s16),

          // Form tips
          const _SectionTitle(
            icon: Icons.tips_and_updates_outlined,
            title: 'Form tips',
          ),
          const SizedBox(height: 10),
          for (final tip in info.formTips)
            _BulletItem(
              icon: Icons.check_circle_outline,
              color: colorScheme.onSurface,
              text: tip,
            ),

          if (info.isCameraTracked) ...[
            const SizedBox(height: AppSpacing.s16),
            const _SectionTitle(
              icon: Icons.videocam_outlined,
              title: 'What Kinetiq checks',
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
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.center_focus_strong_outlined,
                          color: colorScheme.onSurface,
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
                        color: AppColors.accent,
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
          child: info.isCameraTracked
              ? GradientButton(
                  key: const ValueKey('detail-start-camera-button'),
                  onPressed: () {
                    ref
                        .read(selectedExerciseProvider.notifier)
                        .select(info.exercise!);
                    context.pushNamed(AppRoutes.poseName);
                  },
                  icon: Icons.videocam_rounded,
                  label: 'Start with Camera',
                )
              : GradientButton(
                  key: const ValueKey('detail-start-timer-button'),
                  onPressed: () => context.pushNamed(
                    AppRoutes.exerciseTimerName,
                    pathParameters: {'exercise': info.id},
                  ),
                  icon: Icons.timer_outlined,
                  label: 'Start Timer',
                ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 98,
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface;
    return Row(
      children: [
        Icon(icon, color: color, size: 20),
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
