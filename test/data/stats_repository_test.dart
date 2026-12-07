import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyloop/data/local/app_database.dart';
import 'package:studyloop/data/repositories/card_repository.dart';
import 'package:studyloop/data/repositories/stats_repository.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('card snapshots exclude deleted cards and other users', () async {
    final cards = CardRepository(db);
    await cards.createCard(userId: 'u1', deckId: 'd1', front: 'A', back: 'a');
    await cards.createCard(userId: 'u1', deckId: 'd1', front: 'B', back: 'b');
    await cards.createCard(userId: 'u2', deckId: 'd2', front: 'C', back: 'c');

    final first = (await cards.watchCards('d1').first).first;
    await cards.deleteCard(first.id);

    final snapshots = await StatsRepository(db).watchCardSnapshots('u1').first;
    expect(snapshots.length, 1);
  });
}
