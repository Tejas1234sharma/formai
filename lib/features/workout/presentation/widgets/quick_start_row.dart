import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/workout_exercise.dart';
import '../providers/push_up_tracker_controller.dart';
import 'exercise_visuals.dart';

/// Horizontal quick-start strip opening the camera pre-selected to an exercise.
class QuickStartRow extends ConsumerWidget {
  const QuickStartRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exercises = WorkoutExercise.values;

    return SizedBox(
      height: 54,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: exercises.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final exercise = exercises[index];
          return _QuickStartChip(
            key: ValueKey('quick-start-${exercise.name}'),
            exercise: exercise,
            onTap: () {
              ref.read(selectedExerciseProvider.notifier).select(exercise);
              context.pushNamed(AppRoutes.poseName);
            },
          );
        },
      ),
    );
  }
}

class _QuickStartChip extends StatefulWidget {
  const _QuickStartChip({
    required this.exercise,
    required this.onTap,
    super.key,
  });

  final WorkoutExercise exercise;
  final VoidCallback onTap;

  @override
  State<_QuickStartChip> createState() => _QuickStartChipState();
}

class _QuickStartChipState extends State<_QuickStartChip> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Listener(
      onPointerDown: (_) => setState(() => _pressed = true),
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: Material(
          color: colorScheme.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
            side: BorderSide(color: colorScheme.outline, width: 1),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    ExerciseVisuals.iconFor(widget.exercise),
                    size: 19,
                    color: colorScheme.onSurface,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    widget.exercise.label,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
