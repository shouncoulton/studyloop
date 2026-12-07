import 'package:drift/drift.dart';

import '../../domain/stats.dart';
import '../local/app_database.dart';

class StatsRepository {
  StatsRepository(this._db);

  final AppDatabase _db;

  Stream<List<CardSnapshot>> watchCardSnapshots(String userId) {
    final query = _db.select(_db.cards)
      ..where((t) => t.userId.equals(userId) & t.isDeleted.equals(false));
    return query.watch().map((rows) => rows
        .map((e) =>
            CardSnapshot(dueDate: e.dueDate, intervalDays: e.intervalDays))
        .toList());
  }

  Stream<List<ReviewRecord>> watchReviews(String userId) {
    final query = _db.select(_db.reviewLogs)
      ..where((t) => t.userId.equals(userId));
    return query.watch().map((rows) => rows
        .map((e) => ReviewRecord(reviewedAt: e.reviewedAt, rating: e.rating))
        .toList());
  }
}
