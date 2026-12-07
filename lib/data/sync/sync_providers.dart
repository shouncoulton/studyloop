import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';
import '../remote/remote_data_source.dart';
import 'cursor_store.dart';
import 'sync_service.dart';
import 'sync_status.dart';

final remoteDataSourceProvider = Provider<RemoteDataSource>(
  (ref) => FirestoreDataSource(FirebaseFirestore.instance),
);

final cursorStoreProvider = Provider<CursorStore>((ref) => PrefsCursorStore());

final syncServiceProvider = Provider<SyncService>(
  (ref) => SyncService(
    ref.watch(databaseProvider),
    ref.watch(remoteDataSourceProvider),
    ref.watch(cursorStoreProvider),
  ),
);

/// Waits between further attempts after the connection returns.
final reconnectDelaysProvider = Provider<List<Duration>>((ref) => const [
      Duration(seconds: 2),
      Duration(seconds: 5),
      Duration(seconds: 15),
      Duration(seconds: 30),
    ]);

/// Syncs when a user is signed in, after each local change and when the
/// connection returns.
final autoSyncProvider = Provider<void>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId.isEmpty) return;

  final db = ref.watch(databaseProvider);
  final service = ref.watch(syncServiceProvider);

  final subscription = db
      .tableUpdates(TableUpdateQuery.onTable(db.outboxEntries,
          limitUpdateKind: UpdateKind.insert))
      .listen((_) => service.sync(userId));
  ref.onDispose(subscription.cancel);

  var disposed = false;
  ref.onDispose(() => disposed = true);
  final delays = ref.watch(reconnectDelaysProvider);

  // The server is often unreachable for a few seconds after reconnecting.
  Future<void> syncAfterReconnect() async {
    for (final delay in [Duration.zero, ...delays]) {
      await Future<void>.delayed(delay);
      if (disposed || await service.sync(userId)) return;
    }
  }

  ref.listen(onlineProvider, (previous, next) {
    if (previous?.value == false && next.value == true) syncAfterReconnect();
  });

  service.sync(userId);
});
