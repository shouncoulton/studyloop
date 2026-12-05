import 'package:flutter_test/flutter_test.dart';
import 'package:studyloop/domain/stats.dart';

void main() {
  final now = DateTime(2026, 12, 3, 15, 30);

  test('countCards groups by maturity and counts cards due today', () {
    final counts = countCards([
      CardSnapshot(dueDate: DateTime(2026, 12, 3, 9), intervalDays: 0),
      CardSnapshot(dueDate: DateTime(2026, 12, 3), intervalDays: 6),
      CardSnapshot(dueDate: DateTime(2026, 12, 20), intervalDays: 30),
    ], now);

    expect(counts.total, 3);
    expect(counts.dueToday, 2);
    expect(counts.newCards, 1);
    expect(counts.learning, 1);
    expect(counts.mature, 1);
  });

  test('streak counts consecutive days ending today', () {
    final days = [DateTime(2026, 12, 3), DateTime(2026, 12, 2), DateTime(2026, 12, 1)];
    expect(currentStreak(days, now), 3);
  });

  test('streak is still alive if you studied yesterday but not yet today', () {
    final days = [DateTime(2026, 12, 2), DateTime(2026, 12, 1)];
    expect(currentStreak(days, now), 2);
  });

  test('a gap breaks the streak', () {
    final days = [DateTime(2026, 12, 3), DateTime(2026, 12, 1)];
    expect(currentStreak(days, now), 1);
  });

  test('no reviews means no streak', () {
    expect(currentStreak(const [], now), 0);
  });

  test('lastDays returns oldest first with accuracy per day', () {
    final reviews = [
      ReviewRecord(reviewedAt: DateTime(2026, 12, 3, 10), rating: 4),
      ReviewRecord(reviewedAt: DateTime(2026, 12, 3, 11), rating: 1),
      ReviewRecord(reviewedAt: DateTime(2026, 12, 2, 8), rating: 5),
    ];
    final days = lastDays(reviews, now, 3);

    expect(days.map((d) => d.day.day), [1, 2, 3]);
    expect(days[0].accuracy, isNull);
    expect(days[1].accuracy, 100);
    expect(days[2].reviews, 2);
    expect(days[2].accuracy, 50);
  });

  test('overall accuracy treats Again as a miss', () {
    final reviews = [
      ReviewRecord(reviewedAt: now, rating: 1),
      ReviewRecord(reviewedAt: now, rating: 3),
      ReviewRecord(reviewedAt: now, rating: 4),
      ReviewRecord(reviewedAt: now, rating: 5),
    ];
    expect(overallAccuracy(reviews), 75);
    expect(overallAccuracy(const []), isNull);
  });
}
