import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyloop/data/local/app_database.dart';
import 'package:studyloop/data/repositories/card_repository.dart';
import 'package:studyloop/data/repositories/deck_repository.dart';
import 'package:studyloop/data/repositories/review_repository.dart';
import 'package:studyloop/data/sync/outbox.dart';
import 'package:studyloop/domain/sm2_scheduler.dart';

void main() {
  late AppDatabase db;
  late DeckRepository decks;
  late CardRepository cards;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    decks = DeckRepository(db);
    cards = CardRepository(db);
  });
  tearDown(() => db.close());

  Future<List<String>> queued() async => (await db.pendingEntries())
      .map((e) => '${e.operation} ${e.entityType}')
      .toList();

  Future<String> addDeckWithCard() async {
    await decks.createDeck(userId: 'u1', name: 'Biology', colorValue: 1);
    final deck = (await decks.watchDecks('u1').first).single;
    await cards.createCard(userId: 'u1', deckId: deck.id, front: 'Q', back: 'A');
    return deck.id;
  }

  test('creating and updating queue the latest data in order', () async {
    final deckId = await addDeckWithCard();
    await decks.updateDeck(
        id: deckId, name: 'Cells', description: '', colorValue: 1);

    expect(await queued(), ['create deck', 'create card', 'update deck']);
    final last = (await db.pendingEntries()).last;
    expect(jsonDecode(last.payload)['name'], 'Cells');
  });

  test('deleting a deck queues deletes for it and its cards', () async {
    final deckId = await addDeckWithCard();

    await decks.deleteDeck(deckId);

    expect((await queued()).skip(2), ['delete deck', 'delete card']);
    final last = (await db.pendingEntries()).last;
    expect(jsonDecode(last.payload)['isDeleted'], isTrue);
  });

  test('a review queues the card update and the review log', () async {
    await addDeckWithCard();
    final reviews = ReviewRepository(db);
    final card = (await reviews.getDueCards(userId: 'u1')).single;

    await reviews.recordReview(userId: 'u1', card: card, rating: Rating.good);

    expect((await queued()).skip(2), ['update card', 'create review']);
  });
}
