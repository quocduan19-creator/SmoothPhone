import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../state/device_controller.dart';

/// Line chart of real readings over time. Empty history shows an honest empty
/// state instead of a placeholder curve.
class MetricChart extends StatelessWidget {
  const MetricChart({
    super.key,
    required this.points,
    required this.maxY,
    required this.unit,
    this.color = AppColors.emerald,
    this.emptyText = 'Chưa có dữ liệu.',
  });

  final List<MetricPoint> points;
  final double maxY;
  final String unit;
  final Color color;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) {
      return SizedBox(
        height: 140,
        child: Center(child: Text(emptyText, style: const TextStyle(color: AppColors.textSecondary))),
      );
    }
    final first = points.first.time;
    final spots = [
      for (final p in points) FlSpot(p.time.difference(first).inMilliseconds / 1000, p.value),
    ];
    return SizedBox(
      height: 160,
      child: LineChart(
        LineChartData(
          minY: 0,
          maxY: maxY,
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: maxY / 4,
            getDrawingHorizontalLine: (_) => const FlLine(color: AppColors.border, strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            bottomTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 36,
                interval: maxY / 4,
                getTitlesWidget: (v, _) => Text(
                  '${v.round()}$unit',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 10),
                ),
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (items) =>
                  items.map((i) => LineTooltipItem('${i.y.toStringAsFixed(1)}$unit', TextStyle(color: color))).toList(),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              curveSmoothness: 0.2,
              color: color,
              barWidth: 2.5,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(show: true, color: color.withValues(alpha: 0.12)),
            ),
          ],
        ),
        duration: const Duration(milliseconds: 250),
      ),
    );
  }
}
