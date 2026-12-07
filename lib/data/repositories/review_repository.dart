import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/flashcard.dart';
import '../../domain/sm2_scheduler.dart';
import '../local/app_database.dart';
import '../sync/outbox.dart';

class ReviewRepository {
  ReviewRepository(this._db);

  final AppDatabase _db;
  static const _uuid = Uuid();

  Future<List<Flashcard>> getDueCards({
    required String userId,
    String? deckId,
    DateTime? now,
  }) async {
    final cutoff = now ?? DateTime.now();
    final query = _db.select(_db.cards)
      ..where((t) =>
          t.userId.equals(userId) &
          t.isDeleted.equals(false) &
          t.dueDate.isSmallerOrEqualValue(cutoff))
      ..orderBy([(t) => OrderingTerm.asc(t.dueDate)]);

    if (deckId != null) {
      query.where((t) => t.deckId.equals(deckId));
    }

    final rows = await query.get();
    return rows
        .map((e) => Flashcard(
              id: e.id,
              deckId: e.deckId,
              front: e.front,
              back: e.back,
              tags: e.tags,
              easeFactor: e.easeFactor,
              intervalDays: e.intervalDays,
              repetitions: e.repetitions,
              dueDate: e.dueDate,
            ))
        .toList();
  }

  Future<void> recordReview({
    required String userId,
    required Flashcard card,
    required Rating rating,
    DateTime? now,
  }) {
    final time = now ?? DateTime.now();
    final result = schedule(
      easeFactor: card.easeFactor,
      intervalDays: card.intervalDays,
      repetitions: card.repetitions,
      rating: rating,
      now: time,
    );

    return _db.transaction(() async {
      final cardQuery = _db.select(_db.cards)
        ..where((t) => t.id.equals(card.id));
      await (_db.update(_db.cards)..where((t) => t.id.equals(card.id))).write(
        CardsCompanion(
          easeFactor: Value(result.easeFactor),
          intervalDays: Value(result.intervalDays),
          repetitions: Value(result.repetitions),
          dueDate: Value(result.dueDate),
          updatedAt: Value(time),
        ),
      );
      final log = await _db.into(_db.reviewLogs).insertReturning(
            ReviewLogsCompanion.insert(
              id: _uuid.v4(),
              cardId: card.id,
              userId: userId,
              rating: rating.quality,
              reviewedAt: time,
              intervalAfter: result.intervalDays,
            ),
          );

      await _db.enqueue(SyncEntity.card, SyncOperation.update, card.id,
          await cardQuery.getSingle());
      await _db.enqueue(SyncEntity.review, SyncOperation.create, log.id, log);
    });
  }
}
