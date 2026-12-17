import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../domain/stats.dart';
import '../../domain/track_types.dart';
import '../../domain/values.dart';
import 'track_summary.dart';

/// Bars for additive aggregations (totals, counts); a line for levels
/// (latest, average, min, max) where a trend reads better than volume.
class HistoryChart extends StatelessWidget {
  const HistoryChart({super.key, required this.summary, this.height = 200});

  final TrackSummary summary;
  final double height;

  bool get _additive =>
      summary.track.aggregation == Aggregation.sum ||
      summary.track.aggregation == Aggregation.count;

  @override
  Widget build(BuildContext context) {
    final series = summary.series();
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final values = series.map((p) => p.value).whereType<double>();
    final maxY = values.isEmpty ? 1.0 : values.reduce((a, b) => a > b ? a : b);
    final minY = values.isEmpty ? 0.0 : values.reduce((a, b) => a < b ? a : b);
    final labelStyle = theme.textTheme.labelSmall?.copyWith(
      color: c.onSurfaceVariant,
      letterSpacing: 0,
      fontWeight: FontWeight.w500,
    );
    final track = summary.track;

    String fmt(double v) =>
        Values.formatAggregate(v, track.valueType, track.aggregation);

    final bottom = AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        reservedSize: 24,
        interval: 1,
        getTitlesWidget: (x, meta) {
          final i = x.toInt();
          if (i < 0 || i >= series.length) return const SizedBox.shrink();
          final step = (series.length / 4).ceil();
          final last = series.length - 1;
          // Every step-th label plus the last, skipping a stepped label
          // that would crowd the last one.
          if (i != last && (i % step != 0 || last - i < step)) {
            return const SizedBox.shrink();
          }
          return Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              _label(series[i].start, track.frequency),
              style: labelStyle,
            ),
          );
        },
      ),
    );
    const hidden = AxisTitles();
    final grid = FlGridData(
      drawVerticalLine: false,
      getDrawingHorizontalLine: (_) =>
          FlLine(color: c.outlineVariant, strokeWidth: 1),
    );

    final chart = _additive
        ? BarChart(
            BarChartData(
              maxY: maxY == 0 ? 1 : maxY * 1.15,
              gridData: grid,
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                bottomTitles: bottom,
                leftTitles: hidden,
                topTitles: hidden,
                rightTitles: hidden,
              ),
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipColor: (_) => c.onSurface,
                  getTooltipItem: (group, _, rod, _) => BarTooltipItem(
                    '${fmt(rod.toY)}\n${_label(series[group.x].start, track.frequency)}',
                    TextStyle(color: c.surface, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              barGroups: [
                for (final (i, p) in series.indexed)
                  BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: p.value ?? 0,
                        width: series.length > 12 ? 10 : 14,
                        borderRadius: BorderRadius.circular(4),
                        color: i == series.length - 1 ? c.primary : c.onSurface,
                      ),
                    ],
                  ),
              ],
            ),
          )
        : LineChart(
            LineChartData(
              minY: minY - (maxY - minY) * 0.2,
              maxY: maxY + (maxY - minY) * 0.2 + (maxY == minY ? 1 : 0),
              gridData: grid,
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                bottomTitles: bottom,
                leftTitles: hidden,
                topTitles: hidden,
                rightTitles: hidden,
              ),
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipColor: (_) => c.onSurface,
                  getTooltipItems: (spots) => [
                    for (final s in spots)
                      LineTooltipItem(
                        fmt(s.y),
                        TextStyle(
                          color: c.surface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: [
                    for (final (i, p) in series.indexed)
                      if (p.value != null) FlSpot(i.toDouble(), p.value!),
                  ],
                  color: c.primary,
                  barWidth: 3,
                  isCurved: true,
                  preventCurveOverShooting: true,
                  dotData: FlDotData(
                    getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                      radius: 3.5,
                      color: c.surface,
                      strokeColor: c.primary,
                      strokeWidth: 2,
                    ),
                  ),
                ),
              ],
            ),
          );

    return SizedBox(
      height: height,
      child: values.isEmpty
          ? Center(
              child: Text(
                'Your chart appears after the first entry',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: c.onSurfaceVariant,
                ),
              ),
            )
          : chart,
    );
  }

  static String _label(DateTime start, Frequency f) => switch (f) {
    Frequency.daily => DateFormat('d MMM').format(start),
    Frequency.weekly => DateFormat('d MMM').format(start),
    Frequency.monthly => DateFormat('MMM').format(start),
  };
}

/// Tiny trend line for cards.
class Sparkline extends StatelessWidget {
  const Sparkline({
    super.key,
    required this.series,
    this.width = 72,
    this.height = 28,
  });

  final List<PeriodValue> series;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _SparkPainter(series, c.onSurface, c.primary),
      ),
    );
  }
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.series, this.color, this.accent);

  final List<PeriodValue> series;
  final Color color;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final values = series.map((p) => p.value ?? 0).toList();
    if (values.length < 2) return;
    final max = values.reduce((a, b) => a > b ? a : b);
    final min = values.reduce((a, b) => a < b ? a : b);
    final span = (max - min) == 0 ? 1 : max - min;
    final dx = size.width / (values.length - 1);
    Offset at(int i) => Offset(
      i * dx,
      size.height - ((values[i] - min) / span) * (size.height - 4) - 2,
    );
    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < values.length; i++) {
      path.lineTo(at(i).dx, at(i).dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(at(values.length - 1), 2.8, Paint()..color = accent);
  }

  @override
  bool shouldRepaint(_SparkPainter old) => old.series != series;
}
