import 'package:flutter_test/flutter_test.dart';
import 'package:studyloop/domain/sm2_scheduler.dart';

void main() {
  final now = DateTime(2026, 12, 3, 15, 30);

  ScheduleResult run(Rating r,
          {double ease = 2.5, int interval = 0, int reps = 0}) =>
      schedule(
        easeFactor: ease,
        intervalDays: interval,
        repetitions: reps,
        rating: r,
        now: now,
      );

  test('Good on a new card gives a 1 day interval', () {
    final r = run(Rating.good);
    expect(r.intervalDays, 1);
    expect(r.repetitions, 1);
    expect(r.easeFactor, closeTo(2.5, 0.001));
    expect(r.dueDate, DateTime(2026, 12, 4));
  });

  test('second successful review gives 6 days', () {
    final r = run(Rating.good, interval: 1, reps: 1);
    expect(r.intervalDays, 6);
    expect(r.repetitions, 2);
  });

  test('third successful review multiplies by the ease factor', () {
    final r = run(Rating.good, interval: 6, reps: 2);
    expect(r.intervalDays, 15); // 6 x 2.5
    expect(r.repetitions, 3);
  });

  test('Again on a mature card resets it and lowers the ease factor', () {
    final r = run(Rating.again, interval: 30, reps: 5);
    expect(r.intervalDays, 1);
    expect(r.repetitions, 0);
    expect(r.easeFactor, closeTo(1.96, 0.001));
  });

  test('ease factor never drops below 1.3', () {
    final r = run(Rating.again, ease: 1.35);
    expect(r.easeFactor, minEaseFactor);
  });

  test('Hard lowers and Easy raises the ease factor', () {
    expect(run(Rating.hard, interval: 6, reps: 2).easeFactor,
        closeTo(2.36, 0.001));
    expect(run(Rating.easy, interval: 6, reps: 2).easeFactor,
        closeTo(2.6, 0.001));
  });
}
