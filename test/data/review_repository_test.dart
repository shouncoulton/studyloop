import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyloop/data/local/app_database.dart';
import 'package:studyloop/data/repositories/card_repository.dart';
import 'package:studyloop/data/repositories/review_repository.dart';
import 'package:studyloop/domain/sm2_scheduler.dart';

void main() {
  late AppDatabase db;
  late CardRepository cards;
  late ReviewRepository reviews;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    cards = CardRepository(db);
    reviews = ReviewRepository(db);
  });
  tearDown(() => db.close());

  test('a new card is due, and not due after a Good review', () async {
    await cards.createCard(
        userId: 'u1', deckId: 'd1', front: 'Q', back: 'A');

    final due = await reviews.getDueCards(userId: 'u1', deckId: 'd1');
    expect(due.length, 1);

    await reviews.recordReview(
        userId: 'u1', card: due.single, rating: Rating.good);

    expect(await reviews.getDueCards(userId: 'u1', deckId: 'd1'), isEmpty);

    final updated = await cards.getCard(due.single.id);
    expect(updated!.intervalDays, 1);
    expect(updated.repetitions, 1);
  });

  test('a review writes a review log', () async {
    await cards.createCard(
        userId: 'u1', deckId: 'd1', front: 'Q', back: 'A');
    final card =
        (await reviews.getDueCards(userId: 'u1', deckId: 'd1')).single;

    await reviews.recordReview(
        userId: 'u1', card: card, rating: Rating.easy);

    final logs = await db.select(db.reviewLogs).get();
    expect(logs.single.cardId, card.id);
    expect(logs.single.rating, 5);
    expect(logs.single.intervalAfter, 1);
  });

  test('due cards from other decks are excluded', () async {
    await cards.createCard(
        userId: 'u1', deckId: 'd1', front: 'Q1', back: 'A1');
    await cards.createCard(
        userId: 'u1', deckId: 'd2', front: 'Q2', back: 'A2');

    final due = await reviews.getDueCards(userId: 'u1', deckId: 'd1');
    expect(due.single.front, 'Q1');
  });
}
