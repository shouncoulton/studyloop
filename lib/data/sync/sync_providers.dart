import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';
import '../remote/remote_data_source.dart';
import 'sync_service.dart';

final remoteDataSourceProvider = Provider<RemoteDataSource>(
  (ref) => FirestoreDataSource(FirebaseFirestore.instance),
);

final syncServiceProvider = Provider<SyncService>(
  (ref) => SyncService(
    ref.watch(databaseProvider),
    ref.watch(remoteDataSourceProvider),
  ),
);

/// Uploads when a user is signed in, and again after each local change.
final autoSyncProvider = Provider<void>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId.isEmpty) return;

  final db = ref.watch(databaseProvider);
  final service = ref.watch(syncServiceProvider);

  final subscription = db
      .tableUpdates(TableUpdateQuery.onTable(db.outboxEntries,
          limitUpdateKind: UpdateKind.insert))
      .listen((_) => service.push(userId));
  ref.onDispose(subscription.cancel);

  service.push(userId);
});
