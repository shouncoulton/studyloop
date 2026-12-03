import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyloop/data/local/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('create, update and soft-delete a deck', () async {
    final now = DateTime.now();
    await db.into(db.decks).insert(DecksCompanion.insert(
          id: 'd1',
          userId: 'u1',
          name: 'Biology',
          createdAt: now,
          updatedAt: now,
        ));

    var rows = await db.select(db.decks).get();
    expect(rows.length, 1);
    expect(rows.first.name, 'Biology');

    await (db.update(db.decks)..where((t) => t.id.equals('d1')))
        .write(const DecksCompanion(name: Value('Biology 101')));
    rows = await db.select(db.decks).get();
    expect(rows.first.name, 'Biology 101');

    await (db.update(db.decks)..where((t) => t.id.equals('d1')))
        .write(const DecksCompanion(isDeleted: Value(true)));
    final visible = await (db.select(db.decks)
          ..where((t) => t.isDeleted.equals(false)))
        .get();
    expect(visible, isEmpty);
  });

  test('new card gets spaced-repetition defaults', () async {
    final now = DateTime.now();
    await db.into(db.cards).insert(CardsCompanion.insert(
          id: 'c1',
          deckId: 'd1',
          userId: 'u1',
          front: 'Mitochondria',
          back: 'Powerhouse of the cell',
          dueDate: now,
          createdAt: now,
          updatedAt: now,
        ));

    final card = await db.select(db.cards).getSingle();
    expect(card.easeFactor, 2.5);
    expect(card.repetitions, 0);
    expect(card.intervalDays, 0);
  });
}
