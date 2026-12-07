import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/stats.dart';

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

Widget _dayLabel(List<DayStat> days, double value) {
  final i = value.toInt();
  if (i < 0 || i >= days.length) return const SizedBox.shrink();
  return Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Text(_weekdays[days[i].day.weekday - 1],
        style: const TextStyle(fontSize: 11)),
  );
}

const _hidden = AxisTitles(sideTitles: SideTitles(showTitles: false));

class ReviewsBarChart extends StatelessWidget {
  const ReviewsBarChart({super.key, required this.days, required this.color});

  final List<DayStat> days;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final highest = days.fold<int>(0, (m, d) => d.reviews > m ? d.reviews : m);

    return BarChart(BarChartData(
      maxY: (highest < 5 ? 5 : highest + 1).toDouble(),
      alignment: BarChartAlignment.spaceAround,
      gridData: const FlGridData(show: false),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        topTitles: _hidden,
        rightTitles: _hidden,
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 28,
            getTitlesWidget: (value, meta) => value == value.roundToDouble()
                ? Text('${value.toInt()}', style: const TextStyle(fontSize: 11))
                : const SizedBox.shrink(),
          ),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: 1,
            getTitlesWidget: (value, meta) => _dayLabel(days, value),
          ),
        ),
      ),
      barGroups: [
        for (var i = 0; i < days.length; i++)
          BarChartGroupData(x: i, barRods: [
            BarChartRodData(
              toY: days[i].reviews.toDouble(),
              color: color,
              width: 18,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
            ),
          ]),
      ],
    ));
  }
}

class AccuracyLineChart extends StatelessWidget {
  const AccuracyLineChart({super.key, required this.days, required this.color});

  final List<DayStat> days;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final spots = [
      for (var i = 0; i < days.length; i++)
        if (days[i].accuracy != null) FlSpot(i.toDouble(), days[i].accuracy!),
    ];

    return LineChart(LineChartData(
      minX: 0,
      maxX: (days.length - 1).toDouble(),
      minY: 0,
      maxY: 100,
      gridData: const FlGridData(
          show: true, drawVerticalLine: false, horizontalInterval: 25),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        topTitles: _hidden,
        rightTitles: _hidden,
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 40,
            interval: 25,
            getTitlesWidget: (value, meta) =>
                Text('${value.toInt()}%', style: const TextStyle(fontSize: 11)),
          ),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: 1,
            getTitlesWidget: (value, meta) => _dayLabel(days, value),
          ),
        ),
      ),
      lineBarsData: [
        LineChartBarData(
          spots: spots,
          color: color,
          barWidth: 3,
          isCurved: false,
          dotData: const FlDotData(show: true),
        ),
      ],
    ));
  }
}
