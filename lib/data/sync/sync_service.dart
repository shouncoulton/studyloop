import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';

import '../../core/app_exception.dart';
import '../local/app_database.dart';
import '../remote/remote_data_source.dart';
import 'outbox.dart';

class SyncService {
  SyncService(this._db, this._remote);

  final AppDatabase _db;
  final RemoteDataSource _remote;

  Future<void>? _running;
  bool _runAgain = false;
  String _userId = '';

  /// Uploads this user's queued changes. Only one upload runs at a time; a
  /// call made during an upload makes it do one more pass.
  Future<void> push(String userId) {
    _userId = userId;
    if (_running != null) {
      _runAgain = true;
      return _running!;
    }
    return _running = _drain();
  }

  Future<void> _drain() async {
    try {
      do {
        _runAgain = false;
        await _pushOnce(_userId);
      } while (_runAgain);
    } finally {
      _running = null;
    }
  }

  Future<void> _pushOnce(String userId) async {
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
        if (e.type == ErrorType.network) return; // try again later
        blocked.add(entry.entityId);
      }
    }
  }
}
