import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'local/app_database.dart';
import 'repositories/deck_repository.dart';
import 'repositories/card_repository.dart';
import 'repositories/review_repository.dart';
import 'repositories/stats_repository.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final currentUserIdProvider = Provider<String>((ref) => 'local-user');

final deckRepositoryProvider = Provider<DeckRepository>(
  (ref) => DeckRepository(ref.watch(databaseProvider)),
);

final cardRepositoryProvider = Provider<CardRepository>(
  (ref) => CardRepository(ref.watch(databaseProvider)),
);

final reviewRepositoryProvider = Provider<ReviewRepository>(
  (ref) => ReviewRepository(ref.watch(databaseProvider)),
);

final statsRepositoryProvider = Provider<StatsRepository>(
  (ref) => StatsRepository(ref.watch(databaseProvider)),
);
