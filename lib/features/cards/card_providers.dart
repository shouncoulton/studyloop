import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../domain/flashcard.dart';

class CardSearchNotifier extends Notifier<String> {
  @override
  String build() => '';

  void set(String value) => state = value;
}

final cardSearchProvider =
    NotifierProvider.autoDispose<CardSearchNotifier, String>(
        CardSearchNotifier.new);

final cardsProvider = StreamProvider.autoDispose
    .family<List<Flashcard>, String>((ref, deckId) {
  final search = ref.watch(cardSearchProvider);
  return ref.watch(cardRepositoryProvider).watchCards(deckId, search: search);
});

final cardByIdProvider =
    FutureProvider.autoDispose.family<Flashcard?, String>((ref, id) {
  return ref.watch(cardRepositoryProvider).getCard(id);
});
