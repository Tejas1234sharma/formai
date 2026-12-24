import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/motion.dart';
import '../../domain/entities/history_summary.dart';

/// Minimalist weekly bar chart: thin bars, today highlighted in solid orange,
/// other days in monochrome black/white or soft grey track.
class WeeklyWorkoutsChart extends StatelessWidget {
  const WeeklyWorkoutsChart({
    required this.weeklyCounts,
    this.emptyHint,
    super.key,
  });

  final List<DailyWorkoutCount> weeklyCounts;
  final String? emptyHint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final dayFormat = DateFormat('E');

    final maxCount = weeklyCounts.fold<int>(
      0,
      (prev, entry) => math.max(prev, entry.count),
    );
    final hasAny = maxCount > 0;
    final maxY = math.max(3.0, (maxCount + 0.5).toDouble());

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Last 7 days',
                  style: theme.textTheme.titleMedium,
                ),
                const Spacer(),
                if (hasAny)
                  Text(
                    'Today highlighted',
                    style: theme.textTheme.labelSmall,
                  ),
              ],
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 132,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0.0, end: 1.0),
                duration: KinetiqMotion.countDuration,
                curve: KinetiqMotion.curve,
                builder: (context, t, _) {
                  return BarChart(
                    duration: Duration.zero,
                    BarChartData(
                      maxY: maxY,
                      minY: 0,
                      alignment: BarChartAlignment.spaceAround,
                      borderData: FlBorderData(show: false),
                      gridData: const FlGridData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 24,
                            getTitlesWidget: (value, meta) {
                              final index = value.toInt();
                              if (index < 0 || index >= weeklyCounts.length) {
                                return const SizedBox.shrink();
                              }
                              final isToday = index == weeklyCounts.length - 1;
                              final label = dayFormat
                                  .format(weeklyCounts[index].date)
                                  .substring(0, 1);
                              return SideTitleWidget(
                                meta: meta,
                                child: Text(
                                  label,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: isToday
                                        ? FontWeight.w800
                                        : FontWeight.w500,
                                    color: isToday
                                        ? AppColors.accent
                                        : colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      barTouchData: BarTouchData(
                        touchTooltipData: BarTouchTooltipData(
                          getTooltipItem: (group, groupIndex, rod, rodIndex) {
                            final entry = weeklyCounts[group.x];
                            final dateLabel = DateFormat(
                              'MMM d',
                            ).format(entry.date);
                            final unit = entry.count == 1
                                ? 'workout'
                                : 'workouts';
                            return BarTooltipItem(
                              '$dateLabel\n${entry.count} $unit',
                              TextStyle(
                                color: colorScheme.onInverseSurface,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            );
                          },
                        ),
                      ),
                      barGroups: [
                        for (var i = 0; i < weeklyCounts.length; i++)
                          BarChartGroupData(
                            x: i,
                            barRods: [
                              BarChartRodData(
                                toY:
                                    (weeklyCounts[i].count > 0
                                        ? weeklyCounts[i].count.toDouble()
                                        : 0.16) *
                                    t,
                                width: 10,
                                color: i == weeklyCounts.length - 1
                                    ? (weeklyCounts[i].count > 0
                                          ? AppColors.accent
                                          : AppColors.accent.withValues(
                                              alpha: 0.3,
                                            ))
                                    : (weeklyCounts[i].count > 0
                                          ? colorScheme.onSurface
                                          : colorScheme.surfaceContainerHigh),
                                borderRadius: BorderRadius.circular(99),
                              ),
                            ],
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
            if (!hasAny && emptyHint != null) ...[
              const SizedBox(height: 8),
              Text(emptyHint!, style: theme.textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}
