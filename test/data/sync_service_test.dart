import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyloop/core/app_exception.dart';
import 'package:studyloop/data/local/app_database.dart';
import 'package:studyloop/data/providers.dart';
import 'package:studyloop/data/remote/remote_data_source.dart';
import 'package:studyloop/data/repositories/deck_repository.dart';
import 'package:studyloop/data/sync/outbox.dart';
import 'package:studyloop/data/sync/sync_providers.dart';
import 'package:studyloop/data/sync/sync_service.dart';

class FakeRemote implements RemoteDataSource {
  final saved = <String>[];
  AppException? error;

  @override
  Future<void> save(String userId, SyncEntity entity, String id,
      Map<String, dynamic> data) async {
    if (error != null) throw error!;
    saved.add('$userId ${data['name']}');
  }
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
    sync = SyncService(db, remote);
  });
  tearDown(() => db.close());

  Future<void> add(String name, {String userId = 'u1'}) =>
      decks.createDeck(userId: userId, name: name, colorValue: 1);

  test('uploads in order and empties the queue', () async {
    await add('A');
    await add('B');

    await sync.push('u1');

    expect(remote.saved, ['u1 A', 'u1 B']);
    expect(await db.pendingEntries(), isEmpty);
  });

  test('a network failure keeps changes queued for a later try', () async {
    await add('A');
    await add('B');
    remote.error = const AppException('offline', type: ErrorType.network);

    await sync.push('u1');

    final pending = await db.pendingEntries();
    expect(pending.map((e) => e.retryCount), [1, 0]);

    remote.error = null;
    await sync.push('u1');
    expect(await db.pendingEntries(), isEmpty);
  });

  test('another user\'s changes are not uploaded', () async {
    await add('Theirs', userId: 'u2');

    await sync.push('u1');

    expect(remote.saved, isEmpty);
    expect(await db.pendingEntries(), hasLength(1));
  });

  test('a local change is uploaded automatically', () async {
    final container = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      currentUserIdProvider.overrideWithValue('u1'),
      remoteDataSourceProvider.overrideWithValue(remote),
    ]);
    addTearDown(container.dispose);
    container.listen(autoSyncProvider, (_, _) {});

    await add('A');
    await pumpEventQueue();

    expect(remote.saved, ['u1 A']);
  });
}
