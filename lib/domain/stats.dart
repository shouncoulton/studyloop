DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

class CardSnapshot {
  const CardSnapshot({required this.dueDate, required this.intervalDays});

  final DateTime dueDate;
  final int intervalDays;
}

class ReviewRecord {
  const ReviewRecord({required this.reviewedAt, required this.rating});

  final DateTime reviewedAt;
  final int rating;

  bool get recalled => rating >= 3;
}

const matureIntervalDays = 21;

class CardCounts {
  const CardCounts({
    this.total = 0,
    this.dueToday = 0,
    this.newCards = 0,
    this.learning = 0,
    this.mature = 0,
  });

  final int total;
  final int dueToday;
  final int newCards;
  final int learning;
  final int mature;
}

CardCounts countCards(List<CardSnapshot> cards, DateTime now) {
  final endOfToday = DateTime(now.year, now.month, now.day + 1);
  var due = 0, fresh = 0, learning = 0, mature = 0;
  for (final c in cards) {
    if (c.dueDate.isBefore(endOfToday)) due++;
    if (c.intervalDays == 0) {
      fresh++;
    } else if (c.intervalDays < matureIntervalDays) {
      learning++;
    } else {
      mature++;
    }
  }
  return CardCounts(
    total: cards.length,
    dueToday: due,
    newCards: fresh,
    learning: learning,
    mature: mature,
  );
}

Map<DateTime, int> reviewsPerDay(List<ReviewRecord> reviews) {
  final map = <DateTime, int>{};
  for (final r in reviews) {
    final day = dateOnly(r.reviewedAt);
    map[day] = (map[day] ?? 0) + 1;
  }
  return map;
}

int currentStreak(Iterable<DateTime> reviewDays, DateTime now) {
  final days = reviewDays.map(dateOnly).toSet();
  var day = dateOnly(now);
  if (!days.contains(day)) day = DateTime(day.year, day.month, day.day - 1);

  var streak = 0;
  while (days.contains(day)) {
    streak++;
    day = DateTime(day.year, day.month, day.day - 1);
  }
  return streak;
}

class DayStat {
  const DayStat({
    required this.day,
    required this.reviews,
    required this.recalled,
  });

  final DateTime day;
  final int reviews;
  final int recalled;

  double? get accuracy => reviews == 0 ? null : recalled * 100 / reviews;
}

List<DayStat> lastDays(List<ReviewRecord> reviews, DateTime now, int days) {
  final today = dateOnly(now);
  final result = <DayStat>[];
  for (var i = days - 1; i >= 0; i--) {
    final day = DateTime(today.year, today.month, today.day - i);
    final onDay = reviews.where((r) => dateOnly(r.reviewedAt) == day).toList();
    result.add(DayStat(
      day: day,
      reviews: onDay.length,
      recalled: onDay.where((r) => r.recalled).length,
    ));
  }
  return result;
}

double? overallAccuracy(List<ReviewRecord> reviews) {
  if (reviews.isEmpty) return null;
  return reviews.where((r) => r.recalled).length * 100 / reviews.length;
}
