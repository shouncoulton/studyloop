import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';

import '../../core/app_exception.dart';
import '../local/app_database.dart';
import '../remote/remote_data_source.dart';
import 'cursor_store.dart';
import 'outbox.dart';

class SyncService {
  SyncService(this._db, this._remote, this._cursors);

  final AppDatabase _db;
  final RemoteDataSource _remote;
  final CursorStore _cursors;

  Future<bool>? _running;
  bool _runAgain = false;
  String _userId = '';

  /// Downloads new changes, then uploads queued ones. Only one sync runs at a
  /// time; a call made during a sync makes it do one more pass. Returns false
  /// if the server could not be reached.
  Future<bool> sync(String userId) {
    _userId = userId;
    if (_running != null) {
      _runAgain = true;
      return _running!;
    }
    return _running = _drain();
  }

  Future<bool> _drain() async {
    try {
      var reached = false;
      do {
        _runAgain = false;
        final userId = _userId;
        // Download first, so an old queued change cannot overwrite a newer
        // one already on the server.
        reached = await _pull(userId) && await _push(userId);
      } while (_runAgain);
      return reached;
    } finally {
      _running = null;
    }
  }

  Future<bool> _pull(String userId) async {
    try {
      for (final entity in SyncEntity.values) {
        final key = 'sync.$userId.${entity.name}';
        final changes = await _remote.fetch(userId, entity,
            cursor: await _cursors.read(key));

        for (final record in changes.records) {
          try {
            await _merge(userId, entity, record);
          } catch (e) {
            debugPrint('Skipped an invalid ${entity.name}: $e');
          }
        }

        final cursor = changes.cursor;
        if (cursor != null) await _cursors.write(key, cursor);
      }
      return true;
    } on AppException catch (e) {
      debugPrint('Download failed: ${e.message}');
      return false;
    }
  }

  /// Last write wins: the record with the newer updatedAt is kept.
  Future<void> _merge(
      String userId, SyncEntity entity, Map<String, dynamic> record) {
    if (record['userId'] != userId) {
      throw const FormatException('Record belongs to another user');
    }

    return _db.transaction(() async {
      switch (entity) {
        case SyncEntity.deck:
          final remote = DeckEntity.fromJson(record);
          final local = await (_db.select(_db.decks)
                ..where((t) => t.id.equals(remote.id)))
              .getSingleOrNull();
          if (local != null && !remote.updatedAt.isAfter(local.updatedAt)) {
            return;
          }
          await _db.into(_db.decks).insertOnConflictUpdate(remote);
          await _dropQueued(remote.id);
        case SyncEntity.card:
          final remote = CardEntity.fromJson(record);
          final local = await (_db.select(_db.cards)
                ..where((t) => t.id.equals(remote.id)))
              .getSingleOrNull();
          if (local != null && !remote.updatedAt.isAfter(local.updatedAt)) {
            return;
          }
          await _db.into(_db.cards).insertOnConflictUpdate(remote);
          await _dropQueued(remote.id);
        case SyncEntity.review:
          // Reviews never change after they are written.
          await _db
              .into(_db.reviewLogs)
              .insertOnConflictUpdate(ReviewEntity.fromJson(record));
      }
    });
  }

  /// Queued changes older than the downloaded record must not be uploaded.
  Future<void> _dropQueued(String entityId) => (_db.delete(_db.outboxEntries)
        ..where((t) => t.entityId.equals(entityId)))
      .go();

  Future<bool> _push(String userId) async {
    // Records with a failed change; later changes to them must wait.
    final blocked = <String>{};

    for (final entry in await _db.pendingEntries()) {
      final data = jsonDecode(entry.payload) as Map<String, dynamic>;
      if (data['userId'] != userId || blocked.contains(entry.entityId)) {
        continue;
      }

      final row = _db.delete(_db.outboxEntries)
        ..where((t) => t.id.equals(entry.id));
      try {
        await _remote.save(userId, SyncEntity.values.byName(entry.entityType),
            entry.entityId, data);
        await row.go();
      } on AppException catch (e) {
        debugPrint('Sync failed for ${entry.entityType}: ${e.message}');
        await (_db.update(_db.outboxEntries)
              ..where((t) => t.id.equals(entry.id)))
            .write(OutboxEntriesCompanion(
                retryCount: Value(entry.retryCount + 1)));
        if (e.type == ErrorType.network) return false; // try again later
        blocked.add(entry.entityId);
      }
    }
    return true;
  }
}
