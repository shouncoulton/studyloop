import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/deck.dart';
import '../local/app_database.dart';
import '../sync/outbox.dart';

class DeckRepository {
  DeckRepository(this._db);

  final AppDatabase _db;
  static const _uuid = Uuid();

  Stream<List<Deck>> watchDecks(String userId, {String search = ''}) {
    final query = _db.select(_db.decks)
      ..where((t) => t.userId.equals(userId) & t.isDeleted.equals(false))
      ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]);

    final term = search.trim();
    if (term.isNotEmpty) {
      query.where((t) => t.name.like('%$term%'));
    }

    return query.watch().map((rows) => rows.map(_toDeck).toList());
  }

  Stream<Deck?> watchDeck(String id) {
    return (_db.select(_db.decks)
          ..where((t) => t.id.equals(id) & t.isDeleted.equals(false)))
        .watchSingleOrNull()
        .map((row) => row == null ? null : _toDeck(row));
  }

    Future<void> createDeck({
    required String userId,
    required String name,
    String description = '',
    required int colorValue,
  }) {
    final now = DateTime.now();
    final id = _uuid.v4();
    return _db.transaction(() async {
      await _db.into(_db.decks).insert(DecksCompanion.insert(
            id: id,
            userId: userId,
            name: name.trim(),
            description: Value(description.trim()),
            colorValue: Value(colorValue),
            createdAt: now,
            updatedAt: now,
          ));
      await _queue(id, SyncOperation.create);
    });
  }

  Future<void> updateDeck({
    required String id,
    required String name,
    required String description,
    required int colorValue,
  }) {
    return _db.transaction(() async {
      await (_db.update(_db.decks)..where((t) => t.id.equals(id))).write(
        DecksCompanion(
          name: Value(name.trim()),
          description: Value(description.trim()),
          colorValue: Value(colorValue),
          updatedAt: Value(DateTime.now()),
        ),
      );
      await _queue(id, SyncOperation.update);
    });
  }

  Future<void> deleteDeck(String id) {
    return _db.transaction(() async {
      final now = DateTime.now();
      await (_db.update(_db.decks)..where((t) => t.id.equals(id))).write(
        DecksCompanion(isDeleted: const Value(true), updatedAt: Value(now)),
      );
      await _queue(id, SyncOperation.delete);

      final cards = await (_db.select(_db.cards)
            ..where((t) => t.deckId.equals(id) & t.isDeleted.equals(false)))
          .get();
      for (final card in cards) {
        final deleted = card.copyWith(isDeleted: true, updatedAt: now);
        await _db.update(_db.cards).replace(deleted);
        await _db.enqueue(
            SyncEntity.card, SyncOperation.delete, card.id, deleted);
      }
    });
  }

  Future<void> _queue(String id, SyncOperation operation) async {
    final row = await (_db.select(_db.decks)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (row == null) return;
    await _db.enqueue(SyncEntity.deck, operation, id, row);
  }

  Deck _toDeck(DeckEntity e) => Deck(
        id: e.id,
        name: e.name,
        description: e.description,
        colorValue: e.colorValue,
        updatedAt: e.updatedAt,
      );
}
