import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/motion.dart';
import '../../../profile/domain/usecases/calorie_calculator.dart';

/// Apple Fitness–style weekly activity ring card with animated solid orange
/// ring fill from `0` and smooth tabular number count-ups.
class ActivityRingCard extends StatelessWidget {
  const ActivityRingCard({
    required this.workoutsDone,
    required this.weeklyGoal,
    required this.weeklyCalories,
    required this.hasEstimatedCalories,
    required this.weeklyActiveMinutes,
    required this.weeklyReps,
    this.isEmptyHistory = false,
    super.key,
  });

  final int workoutsDone;
  final int weeklyGoal;
  final double? weeklyCalories;
  final bool hasEstimatedCalories;
  final int weeklyActiveMinutes;
  final int weeklyReps;
  final bool isEmptyHistory;

  /// Normalized ring progress in `[0.0, 1.0]`.
  static double calculateProgress({
    required int done,
    required int goal,
  }) {
    if (goal <= 0 || done <= 0) return 0.0;
    return (done / goal).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final progress = calculateProgress(done: workoutsDone, goal: weeklyGoal);

    return Card(
      key: const ValueKey('home-activity-ring-card'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 128,
                  height: 128,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0.0, end: progress),
                    duration: KinetiqMotion.countDuration,
                    curve: KinetiqMotion.curve,
                    builder: (context, animatedProgress, child) {
                      return CustomPaint(
                        painter: _ActivityRingPainter(
                          progress: animatedProgress,
                          trackColor: colorScheme.surfaceContainerHigh,
                          progressColor: AppColors.accent,
                        ),
                        child: child,
                      );
                    },
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedCountText(
                            value: workoutsDone.toDouble(),
                            textKey: const ValueKey('home-ring-ratio'),
                            formatter: (v) => '${v.round()}/$weeklyGoal',
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.9,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          Text(
                            'workouts\nthis week',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelSmall?.copyWith(
                              height: 1.1,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.s24),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _RingStatRow(
                        label: 'Calories',
                        value: weeklyCalories,
                        valueKey: const ValueKey('home-weekly-calories'),
                        formatter: (v) => CalorieCalculator.format(
                          v,
                          estimated: hasEstimatedCalories,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _RingStatRow(
                        label: 'Active min',
                        value: weeklyActiveMinutes.toDouble(),
                        valueKey: const ValueKey('home-weekly-minutes'),
                        formatter: (v) => '${v.round()}',
                      ),
                      const SizedBox(height: 14),
                      _RingStatRow(
                        label: 'Reps',
                        value: weeklyReps.toDouble(),
                        valueKey: const ValueKey('home-weekly-reps'),
                        formatter: (v) => '${v.round()}',
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (isEmptyHistory) ...[
              const SizedBox(height: AppSpacing.s16),
              Text(
                'Finish a workout to start closing your weekly ring.',
                key: const ValueKey('home-empty-activity-hint'),
                style: theme.textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RingStatRow extends StatelessWidget {
  const _RingStatRow({
    required this.label,
    required this.value,
    required this.valueKey,
    required this.formatter,
  });

  final String label;
  final double? value;
  final Key valueKey;
  final String Function(double animatedValue) formatter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final valueStyle = theme.textTheme.titleLarge?.copyWith(
      fontSize: 22,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.6,
      height: 1.05,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (value == null)
          Text('-', key: valueKey, style: valueStyle)
        else
          AnimatedCountText(
            value: value!,
            textKey: valueKey,
            formatter: formatter,
            style: valueStyle,
          ),
        const SizedBox(height: 2),
        Text(label, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

class _ActivityRingPainter extends CustomPainter {
  const _ActivityRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 12.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawArc(rect, 0, math.pi * 2, false, trackPaint);

    if (progress > 0) {
      final activePaint = Paint()
        ..color = progressColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * progress,
        false,
        activePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ActivityRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.progressColor != progressColor;
}
