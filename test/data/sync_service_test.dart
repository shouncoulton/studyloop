import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyloop/core/app_exception.dart';
import 'package:studyloop/data/local/app_database.dart';
import 'package:studyloop/data/providers.dart';
import 'package:studyloop/data/remote/remote_data_source.dart';
import 'package:studyloop/data/repositories/deck_repository.dart';
import 'package:studyloop/data/sync/cursor_store.dart';
import 'package:studyloop/data/sync/outbox.dart';
import 'package:studyloop/data/sync/sync_providers.dart';
import 'package:studyloop/data/sync/sync_service.dart';
import 'package:studyloop/data/sync/sync_status.dart';

class FakeRemote implements RemoteDataSource {
  final saved = <String>[];
  AppException? error; // fails every request
  AppException? uploadError; // fails uploads only
  int unreachable = 0; // how many more downloads fail with a network error

  @override
  Future<void> save(String userId, SyncEntity entity, String id,
      Map<String, dynamic> data) async {
    final failure = error ?? uploadError;
    if (failure != null) throw failure;
    saved.add('$userId ${data['name']}');
  }

  final decks = <Map<String, dynamic>>[];

  @override
  Future<RemoteChanges> fetch(String userId, SyncEntity entity,
      {int? cursor}) async {
    if (error != null) throw error!;
    if (unreachable > 0) {
      unreachable--;
      throw const AppException('not ready', type: ErrorType.network);
    }
    return RemoteChanges(entity == SyncEntity.deck ? decks : const []);
  }
}

class FakeCursors implements CursorStore {
  final values = <String, int>{};

  @override
  Future<int?> read(String key) async => values[key];

  @override
  Future<void> write(String key, int value) async => values[key] = value;
}

void main() {
  late AppDatabase db;
  late DeckRepository decks;
  late FakeRemote remote;
  late SyncService sync;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    decks = DeckRepository(db);
    remote = FakeRemote();
    sync = SyncService(db, remote, FakeCursors());
  });
  tearDown(() => db.close());

  Future<void> add(String name, {String userId = 'u1'}) =>
      decks.createDeck(userId: userId, name: name, colorValue: 1);

  test('uploads in order and empties the queue', () async {
    await add('A');
    await add('B');

    await sync.sync('u1');

    expect(remote.saved, ['u1 A', 'u1 B']);
    expect(await db.pendingEntries(), isEmpty);
  });

  Map<String, dynamic> remoteDeck(String id, String name, DateTime updated) => {
        'id': id,
        'userId': 'u1',
        'name': name,
        'description': '',
        'colorValue': 1,
        'createdAt': updated.millisecondsSinceEpoch,
        'updatedAt': updated.millisecondsSinceEpoch,
        'isDeleted': false,
      };

  test('downloads a deck that is only on the server', () async {
    remote.decks.add(remoteDeck('d1', 'From server', DateTime(2026)));

    await sync.sync('u1');

    expect((await decks.watchDecks('u1').first).single.name, 'From server');
    expect(await db.pendingEntries(), isEmpty);
  });

  test('a newer server copy beats an older queued edit', () async {
    await add('Mine');
    final id = (await decks.watchDecks('u1').first).single.id;
    remote.decks.add(remoteDeck(id, 'Newer', DateTime(2100)));

    await sync.sync('u1');

    expect((await decks.watchDecks('u1').first).single.name, 'Newer');
    expect(remote.saved, isEmpty);
  });

  test('a newer local edit beats an older server copy', () async {
    await add('Mine');
    final id = (await decks.watchDecks('u1').first).single.id;
    remote.decks.add(remoteDeck(id, 'Old', DateTime(2000)));

    await sync.sync('u1');

    expect((await decks.watchDecks('u1').first).single.name, 'Mine');
    expect(remote.saved, ['u1 Mine']);
  });

  test('an invalid server record is skipped', () async {
    remote.decks
      ..add({'id': 'bad', 'userId': 'u1'})
      ..add(remoteDeck('d1', 'Good', DateTime(2026)));

    await sync.sync('u1');

    expect((await decks.watchDecks('u1').first).single.name, 'Good');
  });

  test('a network failure keeps changes queued for a later try', () async {
    await add('A');
    await add('B');
    remote.error = const AppException('offline', type: ErrorType.network);

    await sync.sync('u1');

    expect(await db.pendingEntries(), hasLength(2));

    remote.error = null;
    await sync.sync('u1');
    expect(await db.pendingEntries(), isEmpty);
  });

  test('a failed upload is counted and stays queued', () async {
    await add('A');
    await add('B');
    remote.uploadError =
        const AppException('offline', type: ErrorType.network);

    await sync.sync('u1');

    final pending = await db.pendingEntries();
    expect(pending.map((e) => e.retryCount), [1, 0]);
  });

  test('another user\'s changes are not uploaded', () async {
    await add('Theirs', userId: 'u2');

    await sync.sync('u1');

    expect(remote.saved, isEmpty);
    expect(await db.pendingEntries(), hasLength(1));
  });

  test('a local change is uploaded automatically', () async {
    final container = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      currentUserIdProvider.overrideWithValue('u1'),
      remoteDataSourceProvider.overrideWithValue(remote),
      cursorStoreProvider.overrideWithValue(FakeCursors()),
      onlineProvider.overrideWith((ref) => Stream.value(true)),
    ]);
    addTearDown(container.dispose);
    container.listen(autoSyncProvider, (_, _) {});

    await add('A');
    await pumpEventQueue();

    expect(remote.saved, ['u1 A']);
  });

  ProviderContainer containerWith(Stream<bool> online) {
    final container = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      currentUserIdProvider.overrideWithValue('u1'),
      remoteDataSourceProvider.overrideWithValue(remote),
      cursorStoreProvider.overrideWithValue(FakeCursors()),
      onlineProvider.overrideWith((ref) => online),
      reconnectDelaysProvider
          .overrideWithValue(const [Duration.zero, Duration.zero]),
    ]);
    addTearDown(container.dispose);
    return container;
  }

  test('syncs again when the connection returns', () async {
    final online = StreamController<bool>();
    addTearDown(online.close);
    final container = containerWith(online.stream);
    remote.error = const AppException('offline', type: ErrorType.network);
    container.listen(autoSyncProvider, (_, _) {});
    online.add(false);
    await add('A');
    await pumpEventQueue();
    expect(remote.saved, isEmpty);

    remote.error = null;
    online.add(true);
    await pumpEventQueue();

    expect(remote.saved, ['u1 A']);
  });

  test('keeps trying if the server is not ready after reconnecting', () async {
    final online = StreamController<bool>();
    addTearDown(online.close);
    final container = containerWith(online.stream);
    remote.error = const AppException('offline', type: ErrorType.network);
    container.listen(autoSyncProvider, (_, _) {});
    online.add(false);
    await add('A');
    await pumpEventQueue();

    remote.error = null;
    remote.unreachable = 2;
    online.add(true);
    await pumpEventQueue();

    expect(remote.saved, ['u1 A']);
  });

  test('status is pending offline, failed online, then synced', () async {
    final online = StreamController<bool>();
    addTearDown(online.close);
    final container = containerWith(online.stream);
    container.listen(syncStatusProvider, (_, _) {});
    SyncStatus status() => container.read(syncStatusProvider).status;

    online.add(false);
    await add('A');
    remote.uploadError =
        const AppException('denied', type: ErrorType.server);
    await sync.sync('u1');
    await pumpEventQueue();
    expect(status(), SyncStatus.pending);

    online.add(true);
    await pumpEventQueue();
    expect(status(), SyncStatus.failed);

    remote.uploadError = null;
    await sync.sync('u1');
    await pumpEventQueue();
    expect(status(), SyncStatus.synced);
  });
}
