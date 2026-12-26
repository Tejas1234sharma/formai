import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/motion.dart';
import '../../domain/entities/workout_exercise.dart';
import '../providers/exercise_catalog_provider.dart';
import 'exercise_video_card.dart';

/// Compact, dismissible tutorial banner shown near the top of `/pose` so users
/// know exactly how to place the phone for each exercise.
class PoseSetupTutorialBanner extends ConsumerWidget {
  const PoseSetupTutorialBanner({
    required this.exercise,
    required this.onDismiss,
    super.key,
  });

  final WorkoutExercise exercise;
  final VoidCallback onDismiss;

  String _shortHint(WorkoutExercise exercise) {
    return switch (exercise) {
      WorkoutExercise.squat => 'Portrait · Side or 3/4 view',
      WorkoutExercise.pushUp => 'Portrait · Side view, phone on floor',
      WorkoutExercise.plank => 'Portrait · Side view, full body in frame',
      WorkoutExercise.lunges => 'Portrait · Side view, 2–3m away',
      WorkoutExercise.jumpingJacks =>
        'Portrait · Front view, 2–3m away, side space',
      WorkoutExercise.highKnees => 'Portrait · Front view, 2–3m away',
      WorkoutExercise.mountainClimbers =>
        'Portrait · Side view on floor, 2–3m away',
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final info = ref.watch(exerciseInfoProvider(exercise));
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white12),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => showPoseSetupTutorialSheet(context, exercise),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.info_outline,
                  color: Color(0xFF00E5C4),
                  size: 16,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    _shortHint(exercise),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 6),
                const Text(
                  'Guide',
                  style: TextStyle(
                    color: Color(0xFF00E5C4),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                IconButton(
                  key: const ValueKey('pose-banner-video-button'),
                  onPressed: () => showExerciseVideoSheet(context, info),
                  tooltip: 'Watch video guide',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 28,
                  ),
                  icon: const Icon(
                    Icons.play_circle_outline_rounded,
                    color: AppColors.accent,
                    size: 18,
                  ),
                ),
                IconButton(
                  onPressed: onDismiss,
                  tooltip: 'Hide setup tip',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 28,
                  ),
                  icon: const Icon(
                    Icons.close,
                    color: Colors.white70,
                    size: 16,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens a modal bottom sheet with a simple vector setup diagram and 3 quick
/// positioning steps for [exercise].
Future<void> showPoseSetupTutorialSheet(
  BuildContext context,
  WorkoutExercise exercise,
) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    sheetAnimationStyle: KinetiqMotion.sheetAnimationStyle,
    builder: (context) => _PoseSetupSheetContent(exercise: exercise),
  );
}

class _PoseSetupSheetContent extends ConsumerWidget {
  const _PoseSetupSheetContent({required this.exercise});

  final WorkoutExercise exercise;

  List<String> _tips(WorkoutExercise exercise) {
    return switch (exercise) {
      WorkoutExercise.squat => const [
        'Keep your phone upright (portrait), about waist-high, 2–3m away.',
        'Stand side-on or at a 3/4 angle so hip, knee, and ankle stay visible.',
        'Use bright room lighting and avoid busy backgrounds.',
      ],
      WorkoutExercise.pushUp => const [
        'Place your phone on the floor at your side, upright in portrait mode.',
        'Step 2–3 meters back so your full horizontal body fits in frame.',
        'Keep your shoulder, elbow, wrist, and hip clearly visible.',
      ],
      WorkoutExercise.plank => const [
        'Place your phone on the floor at your side, upright in portrait mode.',
        'Step 2–3 meters back so your full body fits side-on in frame.',
        'Keep shoulder, hip, and ankle aligned (< 10° bend) so the timer runs.',
      ],
      WorkoutExercise.lunges => const [
        'Place your phone at your side, upright in portrait mode, 2–3 meters away.',
        'Stand in side view so your full body stays clearly visible in frame.',
        'Keep torso upright, front knee over ankle, and lower your back knee.',
      ],
      WorkoutExercise.jumpingJacks => const [
        'Place your phone in front of you, upright in portrait mode, 2–3 meters away.',
        'Keep your full body visible with clear space on both sides for arms and legs.',
        'Jump wide with both wrists above head level, then return fully closed.',
      ],
      WorkoutExercise.highKnees => const [
        'Place your phone in front of you, upright in portrait mode, 2–3 meters away.',
        'Stand straight so your full body and both legs stay visible in frame.',
        'Drive alternating knees up to or above hip height (left = 1, right = 2).',
      ],
      WorkoutExercise.mountainClimbers => const [
        'Place your phone at your side on floor level or slightly raised, upright in portrait mode.',
        'Step 2–3 meters back so your full horizontal body fits in the portrait frame.',
        'Stack shoulders above wrists, keep body straight, and drive knees < 90° alternating.',
      ],
    };
  }

  String _trackedLabel(WorkoutExercise exercise) {
    return switch (exercise) {
      WorkoutExercise.squat => 'Tracked: Hip · Knee · Ankle (< 100° depth)',
      WorkoutExercise.pushUp => 'Tracked: Shoulder · Elbow · Wrist (< 90° depth)',
      WorkoutExercise.plank =>
        'Tracked: Shoulder · Hip · Ankle (< 10° deviation)',
      WorkoutExercise.lunges =>
        'Tracked: Front Hip · Knee · Ankle (≤ 100° depth)',
      WorkoutExercise.jumpingJacks =>
        'Tracked: Wrists above head & ankles > 1.5× width',
      WorkoutExercise.highKnees => 'Tracked: Left & right knee y ≤ hip y',
      WorkoutExercise.mountainClimbers =>
        'Tracked: Knee angle (< 90° in, > 140° extended)',
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final info = ref.watch(exerciseInfoProvider(exercise));
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tips = _tips(exercise);

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${exercise.label} Camera Setup',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _trackedLabel(exercise),
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              height: 150,
              width: double.infinity,
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.6,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: CustomPaint(
                painter: _SetupDiagramPainter(
                  exercise: exercise,
                  bodyColor: colorScheme.onSurface,
                  accentColor: colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < tips.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 11,
                      backgroundColor: colorScheme.primaryContainer,
                      foregroundColor: colorScheme.onPrimaryContainer,
                      child: Text(
                        '${i + 1}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(tips[i], style: theme.textTheme.bodyMedium),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: const ValueKey('pose-setup-watch-video-button'),
                onPressed: () => showExerciseVideoSheet(context, info),
                icon: const Icon(
                  Icons.play_circle_outline_rounded,
                  color: AppColors.accent,
                  size: 20,
                ),
                label: const Text('Watch Video Guide'),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Got it'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Simple vector stick-figure diagram illustrating phone placement and the
/// highlighted joints tracked for each exercise.
class _SetupDiagramPainter extends CustomPainter {
  const _SetupDiagramPainter({
    required this.exercise,
    required this.bodyColor,
    required this.accentColor,
  });

  final WorkoutExercise exercise;
  final Color bodyColor;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final floorY = size.height * 0.80;
    final floorPaint = Paint()
      ..color = bodyColor.withValues(alpha: 0.2)
      ..strokeWidth = 2;
    canvas.drawLine(
      Offset(20, floorY),
      Offset(size.width - 20, floorY),
      floorPaint,
    );

    final bodyPaint = Paint()
      ..color = bodyColor.withValues(alpha: 0.8)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final highlightPaint = Paint()
      ..color = accentColor
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final jointPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.fill;

    // Draw small phone icon on the left side.
    final phoneRect = Rect.fromCenter(
      center: Offset(
        size.width * 0.14,
        exercise == WorkoutExercise.squat ||
                exercise == WorkoutExercise.lunges ||
                exercise == WorkoutExercise.jumpingJacks ||
                exercise == WorkoutExercise.highKnees
            ? size.height * 0.50
            : floorY - 16,
      ),
      width: 14,
      height: 26,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(phoneRect, const Radius.circular(3)),
      Paint()
        ..color = accentColor.withValues(alpha: 0.25)
        ..style = PaintingStyle.fill,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(phoneRect, const Radius.circular(3)),
      Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Subtle camera cone lines toward the figure.
    final conePaint = Paint()
      ..color = accentColor.withValues(alpha: 0.22)
      ..strokeWidth = 1.5;
    canvas.drawLine(
      Offset(phoneRect.right + 2, phoneRect.center.dy),
      Offset(size.width * 0.42, size.height * 0.24),
      conePaint,
    );
    canvas.drawLine(
      Offset(phoneRect.right + 2, phoneRect.center.dy),
      Offset(size.width * 0.78, floorY - 4),
      conePaint,
    );

    switch (exercise) {
      case WorkoutExercise.squat:
        final head = Offset(size.width * 0.56, size.height * 0.25);
        final shoulder = Offset(size.width * 0.57, size.height * 0.36);
        final hip = Offset(size.width * 0.65, size.height * 0.56);
        final knee = Offset(size.width * 0.49, size.height * 0.63);
        final ankle = Offset(size.width * 0.55, floorY);

        canvas.drawCircle(head, 11, bodyPaint..style = PaintingStyle.stroke);
        canvas.drawLine(shoulder, hip, bodyPaint);
        canvas.drawLine(hip, knee, highlightPaint);
        canvas.drawLine(knee, ankle, highlightPaint);
        for (final pt in [hip, knee, ankle]) {
          canvas.drawCircle(pt, 5.5, jointPaint);
        }

      case WorkoutExercise.pushUp:
        final ankle = Offset(size.width * 0.76, floorY - 6);
        final hip = Offset(size.width * 0.58, floorY - 28);
        final shoulder = Offset(size.width * 0.39, floorY - 50);
        final elbow = Offset(size.width * 0.44, floorY - 24);
        final wrist = Offset(size.width * 0.39, floorY);
        final head = Offset(size.width * 0.33, floorY - 58);

        canvas.drawCircle(head, 10, bodyPaint..style = PaintingStyle.stroke);
        canvas.drawLine(shoulder, hip, bodyPaint);
        canvas.drawLine(hip, ankle, bodyPaint);
        canvas.drawLine(shoulder, elbow, highlightPaint);
        canvas.drawLine(elbow, wrist, highlightPaint);
        for (final pt in [shoulder, elbow, wrist]) {
          canvas.drawCircle(pt, 5.5, jointPaint);
        }

      case WorkoutExercise.plank:
        final ankle = Offset(size.width * 0.78, floorY - 6);
        final hip = Offset(size.width * 0.59, floorY - 26);
        final shoulder = Offset(size.width * 0.40, floorY - 46);
        final elbow = Offset(size.width * 0.40, floorY - 4);
        final wrist = Offset(size.width * 0.33, floorY - 4);
        final head = Offset(size.width * 0.33, floorY - 53);

        canvas.drawCircle(head, 10, bodyPaint..style = PaintingStyle.stroke);
        canvas.drawLine(shoulder, elbow, bodyPaint);
        canvas.drawLine(elbow, wrist, bodyPaint);
        canvas.drawLine(shoulder, hip, highlightPaint);
        canvas.drawLine(hip, ankle, highlightPaint);
        for (final pt in [shoulder, hip, ankle]) {
          canvas.drawCircle(pt, 5.5, jointPaint);
        }

      case WorkoutExercise.lunges:
        final head = Offset(size.width * 0.55, size.height * 0.22);
        final shoulder = Offset(size.width * 0.55, size.height * 0.34);
        final hip = Offset(size.width * 0.55, size.height * 0.54);
        final frontKnee = Offset(size.width * 0.41, size.height * 0.56);
        final frontAnkle = Offset(size.width * 0.41, floorY);
        final backKnee = Offset(size.width * 0.61, floorY - 12);
        final backAnkle = Offset(size.width * 0.72, floorY - 2);

        canvas.drawCircle(head, 10, bodyPaint..style = PaintingStyle.stroke);
        canvas.drawLine(shoulder, hip, bodyPaint);
        // Back leg.
        canvas.drawLine(hip, backKnee, bodyPaint);
        canvas.drawLine(backKnee, backAnkle, bodyPaint);
        // Front leg highlighted.
        canvas.drawLine(hip, frontKnee, highlightPaint);
        canvas.drawLine(frontKnee, frontAnkle, highlightPaint);
        for (final pt in [hip, frontKnee, frontAnkle]) {
          canvas.drawCircle(pt, 5.5, jointPaint);
        }

      case WorkoutExercise.jumpingJacks:
        final cx = size.width * 0.56;
        final head = Offset(cx, size.height * 0.22);
        final shoulder = Offset(cx, size.height * 0.34);
        final hip = Offset(cx, size.height * 0.56);
        final leftWrist = Offset(cx - 34, size.height * 0.12);
        final rightWrist = Offset(cx + 34, size.height * 0.12);
        final leftAnkle = Offset(cx - 28, floorY);
        final rightAnkle = Offset(cx + 28, floorY);

        canvas.drawCircle(head, 10, bodyPaint..style = PaintingStyle.stroke);
        canvas.drawLine(shoulder, hip, bodyPaint);
        canvas.drawLine(shoulder, leftWrist, highlightPaint);
        canvas.drawLine(shoulder, rightWrist, highlightPaint);
        canvas.drawLine(hip, leftAnkle, highlightPaint);
        canvas.drawLine(hip, rightAnkle, highlightPaint);
        for (final pt in [leftWrist, rightWrist, leftAnkle, rightAnkle]) {
          canvas.drawCircle(pt, 5.5, jointPaint);
        }

      case WorkoutExercise.highKnees:
        final cx = size.width * 0.56;
        final head = Offset(cx, size.height * 0.22);
        final shoulder = Offset(cx, size.height * 0.34);
        final hip = Offset(cx, size.height * 0.55);
        final liftedKnee = Offset(cx + 22, size.height * 0.52);
        final liftedAnkle = Offset(cx + 22, size.height * 0.69);
        final standingKnee = Offset(cx - 10, size.height * 0.67);
        final standingAnkle = Offset(cx - 10, floorY);

        canvas.drawCircle(head, 10, bodyPaint..style = PaintingStyle.stroke);
        canvas.drawLine(shoulder, hip, bodyPaint);
        canvas.drawLine(hip, standingKnee, bodyPaint);
        canvas.drawLine(standingKnee, standingAnkle, bodyPaint);
        canvas.drawLine(hip, liftedKnee, highlightPaint);
        canvas.drawLine(liftedKnee, liftedAnkle, highlightPaint);
        for (final pt in [hip, liftedKnee]) {
          canvas.drawCircle(pt, 5.5, jointPaint);
        }

      case WorkoutExercise.mountainClimbers:
        final shoulder = Offset(size.width * 0.40, floorY - 50);
        final wrist = Offset(size.width * 0.40, floorY);
        final hip = Offset(size.width * 0.59, floorY - 30);
        final extAnkle = Offset(size.width * 0.78, floorY - 6);
        final tuckKnee = Offset(size.width * 0.49, floorY - 22);
        final tuckAnkle = Offset(size.width * 0.58, floorY - 4);
        final head = Offset(size.width * 0.33, floorY - 58);

        canvas.drawCircle(head, 10, bodyPaint..style = PaintingStyle.stroke);
        canvas.drawLine(shoulder, wrist, bodyPaint);
        canvas.drawLine(shoulder, hip, bodyPaint);
        canvas.drawLine(hip, extAnkle, bodyPaint);
        canvas.drawLine(hip, tuckKnee, highlightPaint);
        canvas.drawLine(tuckKnee, tuckAnkle, highlightPaint);
        for (final pt in [hip, tuckKnee, tuckAnkle]) {
          canvas.drawCircle(pt, 5.5, jointPaint);
        }
    }
  }

  @override
  bool shouldRepaint(covariant _SetupDiagramPainter oldDelegate) {
    return oldDelegate.exercise != exercise ||
        oldDelegate.bodyColor != bodyColor ||
        oldDelegate.accentColor != accentColor;
  }
}
