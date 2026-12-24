import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/motion.dart';
import '../../domain/entities/history_summary.dart';

/// Bar chart showing workouts per week over the last 4 weeks.
class MonthlyWorkoutsChart extends StatelessWidget {
  const MonthlyWorkoutsChart({required this.monthlyWeeklyCounts, super.key});

  final List<WeeklyWorkoutCount> monthlyWeeklyCounts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final shortDate = DateFormat('MMM d');

    final maxCount = monthlyWeeklyCounts.fold<int>(
      0,
      (prev, entry) => math.max(prev, entry.count),
    );
    final maxY = math.max(4.0, (maxCount + 1).toDouble());
    final interval = math.max(1.0, (maxY / 4).ceilToDouble());

    return Card(
      key: const ValueKey('history-monthly-chart'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Last 4 weeks',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 170,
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
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: interval,
                        getDrawingHorizontalLine: (value) => FlLine(
                          color: colorScheme.outlineVariant.withValues(
                            alpha: 0.4,
                          ),
                          strokeWidth: 1,
                        ),
                      ),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            interval: interval,
                            getTitlesWidget: (value, meta) {
                              if (value % 1 != 0) {
                                return const SizedBox.shrink();
                              }
                              return SideTitleWidget(
                                meta: meta,
                                child: Text(
                                  '${value.toInt()}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            getTitlesWidget: (value, meta) {
                              final index = value.toInt();
                              if (index < 0 ||
                                  index >= monthlyWeeklyCounts.length) {
                                return const SizedBox.shrink();
                              }
                              final isLatest =
                                  index == monthlyWeeklyCounts.length - 1;
                              final label = isLatest
                                  ? 'This wk'
                                  : shortDate.format(
                                      monthlyWeeklyCounts[index].weekStart,
                                    );
                              return SideTitleWidget(
                                meta: meta,
                                child: Text(
                                  label,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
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
                            final entry = monthlyWeeklyCounts[group.x];
                            final range =
                                '${shortDate.format(entry.weekStart)}–${shortDate.format(entry.weekEnd)}';
                            final unit = entry.count == 1
                                ? 'workout'
                                : 'workouts';
                            return BarTooltipItem(
                              '$range\n${entry.count} $unit',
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
                        for (var i = 0; i < monthlyWeeklyCounts.length; i++)
                          BarChartGroupData(
                            x: i,
                            barRods: [
                              BarChartRodData(
                                toY:
                                    monthlyWeeklyCounts[i].count.toDouble() * t,
                                width: 28,
                                color: monthlyWeeklyCounts[i].count > 0
                                    ? colorScheme.onSurface
                                    : colorScheme.surfaceContainerHighest,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(6),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
