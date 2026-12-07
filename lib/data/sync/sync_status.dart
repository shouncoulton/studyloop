import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';

/// Whether the device has a network connection.
final onlineProvider = StreamProvider<bool>((ref) async* {
  final connectivity = Connectivity();
  bool isOnline(List<ConnectivityResult> results) =>
      !results.contains(ConnectivityResult.none);

  yield isOnline(await connectivity.checkConnectivity());
  yield* connectivity.onConnectivityChanged.map(isOnline);
});

enum SyncStatus { synced, pending, failed }

/// Retry counts of the signed-in user's queued changes.
final _queuedRetriesProvider = StreamProvider<List<int>>((ref) {
  final db = ref.watch(databaseProvider);
  final userId = ref.watch(currentUserIdProvider);

  return db.select(db.outboxEntries).watch().map((entries) => [
        for (final e in entries)
          if (jsonDecode(e.payload)['userId'] == userId) e.retryCount,
      ]);
});

final syncStatusProvider = Provider<({SyncStatus status, int count})>((ref) {
  final retries = ref.watch(_queuedRetriesProvider).value ?? const [];
  final online = ref.watch(onlineProvider).value ?? true;

  final SyncStatus status;
  if (retries.isEmpty) {
    status = SyncStatus.synced;
  } else if (online && retries.any((count) => count > 0)) {
    status = SyncStatus.failed;
  } else {
    status = SyncStatus.pending; // waiting, for example while offline
  }
  return (status: status, count: retries.length);
});
