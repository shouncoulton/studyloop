import 'package:flutter/widgets.dart';

class StreakHeatmap extends StatelessWidget {
  const StreakHeatmap({
    super.key,
    required this.counts,
    required this.color,
    required this.emptyColor,
    this.weeks = 12,
    this.gap = 3,
    this.now,
  });

  final Map<DateTime, int> counts;
  final Color color;
  final Color emptyColor;
  final int weeks;
  final double gap;
  final DateTime? now;

  static double _intensity(int n) {
    if (n <= 0) return 0;
    if (n <= 2) return 0.35;
    if (n <= 5) return 0.6;
    if (n <= 9) return 0.8;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    final monday =
        DateTime(today.year, today.month, today.day - (today.weekday - 1));
    final start = DateTime(monday.year, monday.month, monday.day - (weeks - 1) * 7);

    return LayoutBuilder(builder: (context, constraints) {
      final cell =
          ((constraints.maxWidth - gap * (weeks - 1)) / weeks).clamp(6.0, 28.0);

      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var w = 0; w < weeks; w++)
            Padding(
              padding: EdgeInsets.only(right: w == weeks - 1 ? 0 : gap),
              child: Column(
                children: [
                  for (var d = 0; d < 7; d++)
                    _cell(
                      DateTime(start.year, start.month, start.day + w * 7 + d),
                      today,
                      cell,
                      isLast: d == 6,
                    ),
                ],
              ),
            ),
        ],
      );
    });
  }

  Widget _cell(DateTime date, DateTime today, double size,
      {required bool isLast}) {
    Color fill;
    if (date.isAfter(today)) {
      fill = const Color(0x00000000);
    } else {
      final n = counts[date] ?? 0;
      fill = n == 0 ? emptyColor : color.withValues(alpha: _intensity(n));
    }
    return Container(
      width: size,
      height: size,
      margin: EdgeInsets.only(bottom: isLast ? 0 : gap),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }
}
