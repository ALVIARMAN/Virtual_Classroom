import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../models/grade_dashboard.dart';

class GradeDistributionChart extends StatelessWidget {
  const GradeDistributionChart({super.key, required this.distribution});

  final List<GradeDistributionBucket> distribution;

  @override
  Widget build(BuildContext context) {
    if (distribution.every((b) => b.count == 0)) {
      return const SizedBox(
        height: 200,
        child: Center(child: Text('No graded submissions yet')),
      );
    }

    final colors = [
      Theme.of(context).colorScheme.error,
      Theme.of(context).colorScheme.tertiary,
      Theme.of(context).colorScheme.secondary,
      Theme.of(context).colorScheme.primary,
      Colors.green,
    ];

    return SizedBox(
      height: 220,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: distribution.map((b) => b.count).fold<int>(0, (a, b) => a > b ? a : b).toDouble() + 1,
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index < 0 || index >= distribution.length) return const SizedBox.shrink();
                  // For 10 buckets, we might want to skip some labels if it's too crowded, 
                  // but let's try showing all first.
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Transform.rotate(
                      angle: -0.5,
                      child: Text(
                        distribution[index].bucket,
                        style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold),
                      ),
                    ),
                  );
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                getTitlesWidget: (value, meta) {
                  if (value % 1 != 0) return const SizedBox.shrink();
                  return Text(
                    value.toInt().toString(),
                    style: const TextStyle(fontSize: 10),
                    textAlign: TextAlign.center,
                  );
                },
              ),
            ),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          gridData: const FlGridData(show: true, drawVerticalLine: false),
          barGroups: [
            for (var i = 0; i < distribution.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: distribution[i].count.toDouble(),
                    color: colors[i % colors.length],
                    width: 16,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
