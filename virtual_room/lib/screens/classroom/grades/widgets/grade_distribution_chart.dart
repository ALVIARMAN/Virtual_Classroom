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
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(distribution[index].bucket, style: const TextStyle(fontSize: 10)),
                  );
                },
              ),
            ),
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 28)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          barGroups: [
            for (var i = 0; i < distribution.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: distribution[i].count.toDouble(),
                    color: colors[i % colors.length],
                    width: 20,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
