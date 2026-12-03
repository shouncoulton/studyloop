import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../domain/deck.dart';

class DeckSearchNotifier extends Notifier<String> {
  @override
  String build() => '';

  void set(String value) => state = value;
}

final deckSearchProvider =
    NotifierProvider<DeckSearchNotifier, String>(DeckSearchNotifier.new);

final decksProvider = StreamProvider<List<Deck>>((ref) {
  final repo = ref.watch(deckRepositoryProvider);
  final userId = ref.watch(currentUserIdProvider);
  final search = ref.watch(deckSearchProvider);
  return repo.watchDecks(userId, search: search);
});

final deckByIdProvider =
    StreamProvider.autoDispose.family<Deck?, String>((ref, id) {
  return ref.watch(deckRepositoryProvider).watchDeck(id);
});
