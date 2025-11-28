import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../models/safety_score_model.dart';

/// Re-usable 14-day stacked bar chart (PPE + Posture).
/// Accepts any history list; handles < 14 days gracefully.
class ViolationChart extends StatelessWidget {
  final List<ViolationHistoryPoint> history;
  final double? maxY; // optional custom max
  final bool showLegend;
  final bool showTooltips;
  final double barWidth;
  final EdgeInsets padding;

  const ViolationChart({
    super.key,
    required this.history,
    this.maxY,
    this.showLegend = true,
    this.showTooltips = true,
    this.barWidth = 8,
    this.padding = const EdgeInsets.all(16),
  });

  /* ----------------------------------------------------------------- */
  /* Helpers                                                           */
  /* ----------------------------------------------------------------- */
  List<ViolationHistoryPoint> get _last14 {
    if (history.length > 14) return history.sublist(history.length - 14);
    return history;
  }

  double get _calculatedMaxY {
    if (maxY != null) return maxY!;
    if (_last14.isEmpty) return 2;
    return _last14.map((e) => e.totalViolations).reduce((a, b) => a > b ? a : b) + 2;
  }

  /* ----------------------------------------------------------------- */
  /* Chart                                                             */
  /* ----------------------------------------------------------------- */
  @override
  Widget build(BuildContext context) {
    final data = _last14;
    if (data.isEmpty) {
      return const Center(child: Text('No violation data available'));
    }

    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Last 14 Days – Violations', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          if (showLegend) ...[
            const SizedBox(height: 12),
            _legend(),
          ],
          const SizedBox(height: 16),
          SizedBox(
            height: 250,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: _calculatedMaxY,
                barTouchData: showTooltips ? _touchData() : BarTouchData(enabled: false),
                titlesData: _titlesData(data),
                gridData: FlGridData(show: true, drawVerticalLine: false, horizontalInterval: 1),
                borderData: FlBorderData(show: false),
                barGroups: List.generate(data.length, (i) => _barGroup(i, data[i])),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /* ---------------------------- legend ---------------------------- */
  Widget _legend() {
    return Row(
      children: [
        _legendItem('PPE', Colors.red),
        const SizedBox(width: 16),
        _legendItem('Posture', Colors.orange),
      ],
    );
  }

  Widget _legendItem(String label, Color color) {
    return Row(
      children: [
        Container(width: 16, height: 16, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4))),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }

  /* ---------------------------- touch ---------------------------- */
  BarTouchData _touchData() {
    return BarTouchData(
      enabled: true,
      touchTooltipData: BarTouchTooltipData(
        getTooltipItem: (group, groupIndex, rod, rodIndex) {
          final date = _last14[group.x.toInt()].date;
          final type = rodIndex == 0 ? 'PPE' : 'Posture';
          return BarTooltipItem(
            '${DateFormat('MMM dd').format(date)}\n',
            const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            children: [TextSpan(text: '$type: ${rod.toY.toInt()}')],
          );
        },
      ),
    );
  }

  /* ---------------------------- titles ---------------------------- */
  FlTitlesData _titlesData(List<ViolationHistoryPoint> data) {
    return FlTitlesData(
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 22,
          getTitlesWidget: (val, _) {
            final idx = val.toInt();
            if (idx >= data.length) return const SizedBox();
            final d = data[idx].date;
            return Text('${d.day}/${d.month}', style: const TextStyle(fontSize: 10));
          },
        ),
      ),
      leftTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 40,
          interval: 1,
          getTitlesWidget: (val, _) => Text(val.toInt().toString(), style: const TextStyle(fontSize: 12)),
        ),
      ),
      topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
      rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
    );
  }

  /* ---------------------------- bars ---------------------------- */
  BarChartGroupData _barGroup(int x, ViolationHistoryPoint point) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(toY: point.ppeViolations.toDouble(), color: Colors.red, width: barWidth),
        BarChartRodData(toY: point.postureViolations.toDouble(), color: Colors.orange, width: barWidth),
      ],
    );
  }
}