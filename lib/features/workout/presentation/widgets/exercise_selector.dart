import 'package:material_ui/material_ui.dart';

import '../../domain/entities/workout_exercise.dart';

/// Compact segmented selector allowing the user to switch between Squat,
/// Push-up, Plank, and Lunges tracking over the live camera preview.
class ExerciseSelector extends StatelessWidget {
  const ExerciseSelector({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final WorkoutExercise selected;
  final ValueChanged<WorkoutExercise> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white12),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final exercise in WorkoutExercise.values)
              _SegmentChip(
                label: exercise.label,
                isSelected: exercise == selected,
                onTap: () => onSelected(exercise),
              ),
          ],
        ),
      ),
    );
  }
}

class _SegmentChip extends StatelessWidget {
  const _SegmentChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? const Color(0xFF00E5C4) : Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.black : Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
