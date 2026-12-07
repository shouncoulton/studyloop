import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../local/app_database.dart';

enum SyncEntity { deck, card, review }

enum SyncOperation { create, update, delete }

extension Outbox on AppDatabase {
  Future<void> enqueue(
    SyncEntity entity,
    SyncOperation operation,
    String entityId,
    DataClass row,
  ) {
    return into(outboxEntries).insert(OutboxEntriesCompanion.insert(
      id: const Uuid().v4(),
      entityType: entity.name,
      entityId: entityId,
      operation: operation.name,
      payload: jsonEncode(row.toJson()),
      createdAt: DateTime.now(),
    ));
  }

  Future<List<OutboxEntity>> pendingEntries() {
    return (select(outboxEntries)
          ..orderBy([(t) => OrderingTerm.asc(t.rowId)]))
        .get();
  }
}
