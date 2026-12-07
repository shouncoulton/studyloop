import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/flashcard.dart';
import '../local/app_database.dart';
import '../sync/outbox.dart';

class CardRepository {
  CardRepository(this._db);

  final AppDatabase _db;
  static const _uuid = Uuid();

  Stream<List<Flashcard>> watchCards(String deckId, {String search = ''}) {
    final query = _db.select(_db.cards)
      ..where((t) => t.deckId.equals(deckId) & t.isDeleted.equals(false))
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);

    final term = search.trim();
    if (term.isNotEmpty) {
      query.where((t) =>
          t.front.like('%$term%') |
          t.back.like('%$term%') |
          t.tags.like('%$term%'));
    }

    return query.watch().map((rows) => rows.map(_toCard).toList());
  }

  Future<Flashcard?> getCard(String id) async {
    final row = await (_db.select(_db.cards)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    return row == null ? null : _toCard(row);
  }

    Future<void> createCard({
    required String userId,
    required String deckId,
    required String front,
    required String back,
    String tags = '',
  }) {
    final now = DateTime.now();
    final id = _uuid.v4();
    return _db.transaction(() async {
      await _db.into(_db.cards).insert(CardsCompanion.insert(
            id: id,
            deckId: deckId,
            userId: userId,
            front: front.trim(),
            back: back.trim(),
            tags: Value(normalizeTags(tags)),
            dueDate: now, // a new card is due immediately
            createdAt: now,
            updatedAt: now,
          ));
      await _queue(id, SyncOperation.create);
    });
  }

  Future<void> updateCard({
    required String id,
    required String front,
    required String back,
    required String tags,
  }) {
    return _db.transaction(() async {
      await (_db.update(_db.cards)..where((t) => t.id.equals(id))).write(
        CardsCompanion(
          front: Value(front.trim()),
          back: Value(back.trim()),
          tags: Value(normalizeTags(tags)),
          updatedAt: Value(DateTime.now()),
        ),
      );
      await _queue(id, SyncOperation.update);
    });
  }

  Future<void> deleteCard(String id) {
    return _db.transaction(() async {
      await (_db.update(_db.cards)..where((t) => t.id.equals(id))).write(
        CardsCompanion(
          isDeleted: const Value(true),
          updatedAt: Value(DateTime.now()),
        ),
      );
      await _queue(id, SyncOperation.delete);
    });
  }

  Future<void> _queue(String id, SyncOperation operation) async {
    final row = await (_db.select(_db.cards)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (row == null) return;
    await _db.enqueue(SyncEntity.card, operation, id, row);
  }

  Flashcard _toCard(CardEntity e) => Flashcard(
        id: e.id,
        deckId: e.deckId,
        front: e.front,
        back: e.back,
        tags: e.tags,
        easeFactor: e.easeFactor,
        intervalDays: e.intervalDays,
        repetitions: e.repetitions,
        dueDate: e.dueDate,
      );
}
