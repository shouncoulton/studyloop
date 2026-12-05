import 'dart:math' as math;

enum Rating {
  again(1, 'Again'),
  hard(3, 'Hard'),
  good(4, 'Good'),
  easy(5, 'Easy');

  const Rating(this.quality, this.label);

  final int quality;
  final String label;
}

class ScheduleResult {
  const ScheduleResult({
    required this.easeFactor,
    required this.intervalDays,
    required this.repetitions,
    required this.dueDate,
  });

  final double easeFactor;
  final int intervalDays;
  final int repetitions;
  final DateTime dueDate;
}

const double minEaseFactor = 1.3;

ScheduleResult schedule({
  required double easeFactor,
  required int intervalDays,
  required int repetitions,
  required Rating rating,
  required DateTime now,
}) {
  final q = rating.quality;

  final newEase = math.max(
    minEaseFactor,
    easeFactor + (0.1 - (5 - q) * (0.08 + (5 - q) * 0.02)),
  );

  int newRepetitions;
  int newInterval;
  if (q < 3) {
    newRepetitions = 0;
    newInterval = 1;
  } else {
    newRepetitions = repetitions + 1;
    if (newRepetitions == 1) {
      newInterval = 1;
    } else if (newRepetitions == 2) {
      newInterval = 6;
    } else {
      newInterval = math.max(1, (intervalDays * easeFactor).round());
    }
  }

  final dueDate = DateTime(now.year, now.month, now.day + newInterval);

  return ScheduleResult(
    easeFactor: newEase,
    intervalDays: newInterval,
    repetitions: newRepetitions,
    dueDate: dueDate,
  );
}
