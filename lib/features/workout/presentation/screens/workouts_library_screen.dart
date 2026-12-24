import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/motion.dart';
import '../providers/exercise_catalog_provider.dart';
import '../widgets/exercise_card.dart';

/// Dedicated Workouts tab showcasing the full FormAI exercise library with
/// staggered card entrance.
class WorkoutsLibraryScreen extends ConsumerWidget {
  const WorkoutsLibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exercises = ref.watch(exerciseCatalogProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Workouts')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          AppSpacing.s16,
          AppSpacing.screenHorizontal,
          AppSpacing.s32,
        ),
        children: [
          StaggeredFadeSlide(
            index: 0,
            child: Text(
              'Pick an exercise to view form tips, common mistakes, and start camera tracking.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s16),
          for (var i = 0; i < exercises.length; i++) ...[
            StaggeredFadeSlide(
              key: ValueKey('exercise-item-${exercises[i].id}'),
              index: i + 1,
              child: ExerciseCard(
                info: exercises[i],
                onTap: () => context.pushNamed(
                  AppRoutes.exerciseDetailName,
                  pathParameters: {'exercise': exercises[i].exercise.name},
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s16),
          ],
        ],
      ),
    );
  }
}
