import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyloop/data/local/app_database.dart';
import 'package:studyloop/data/repositories/card_repository.dart';

void main() {
  late AppDatabase db;
  late CardRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = CardRepository(db);
  });
  tearDown(() => db.close());

  Future<void> add(String front, String back, {String tags = ''}) =>
      repo.createCard(
          userId: 'u1', deckId: 'd1', front: front, back: back, tags: tags);

  test('new card is due immediately and tags are normalised', () async {
    await add('Mitochondria', 'Powerhouse', tags: ' Biology , Cells ');

    final card = (await repo.watchCards('d1').first).single;
    expect(card.tags, 'biology,cells');
    expect(card.dueDate.isAfter(DateTime.now()), isFalse);
    expect(card.easeFactor, 2.5);
  });

  test('search matches front, back and tags', () async {
    await add('Mitochondria', 'Powerhouse', tags: 'biology');
    await add('Nucleus', 'Holds the DNA');

    expect((await repo.watchCards('d1', search: 'mito').first).length, 1);
    expect((await repo.watchCards('d1', search: 'dna').first).length, 1);
    expect((await repo.watchCards('d1', search: 'biology').first).length, 1);
  });

  test('update changes the card', () async {
    await add('Old', 'Old answer');
    final card = (await repo.watchCards('d1').first).single;

    await repo.updateCard(
        id: card.id, front: 'New', back: 'New answer', tags: 'x');

    final updated = await repo.getCard(card.id);
    expect(updated!.front, 'New');
    expect(updated.tags, 'x');
  });

  test('delete hides the card from the list', () async {
    await add('Temp', 'Temp');
    final card = (await repo.watchCards('d1').first).single;

    await repo.deleteCard(card.id);

    expect(await repo.watchCards('d1').first, isEmpty);
  });
}
