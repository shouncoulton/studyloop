import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyloop/data/local/app_database.dart';
import 'package:studyloop/data/repositories/deck_repository.dart';

void main() {
  late AppDatabase db;
  late DeckRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = DeckRepository(db);
  });
  tearDown(() => db.close());

  test('created deck is returned by watchDecks', () async {
    await repo.createDeck(userId: 'u1', name: 'Biology', colorValue: 0xFF009688);

    final decks = await repo.watchDecks('u1').first;
    expect(decks.single.name, 'Biology');
  });

  test('search filters decks by name', () async {
    await repo.createDeck(userId: 'u1', name: 'Biology', colorValue: 0xFF009688);
    await repo.createDeck(userId: 'u1', name: 'Chemistry', colorValue: 0xFFFF9800);

    final decks = await repo.watchDecks('u1', search: 'bio').first;
    expect(decks.length, 1);
    expect(decks.first.name, 'Biology');
  });

  test('deleting a deck hides it and its cards', () async {
    await repo.createDeck(userId: 'u1', name: 'Biology', colorValue: 0xFF009688);
    final deck = (await repo.watchDecks('u1').first).single;

    final now = DateTime.now();
    await db.into(db.cards).insert(CardsCompanion.insert(
          id: 'c1',
          deckId: deck.id,
          userId: 'u1',
          front: 'Mitochondria',
          back: 'Powerhouse of the cell',
          dueDate: now,
          createdAt: now,
          updatedAt: now,
        ));

    await repo.deleteDeck(deck.id);

    expect(await repo.watchDecks('u1').first, isEmpty);
    final card = await db.select(db.cards).getSingle();
    expect(card.isDeleted, isTrue);
  });
}
