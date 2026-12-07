import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../domain/flashcard.dart';
import '../../domain/sm2_scheduler.dart';

class StudyState {
  const StudyState({
    required this.cards,
    this.index = 0,
    this.revealed = false,
    this.again = 0,
    this.hard = 0,
    this.good = 0,
    this.easy = 0,
  });

  final List<Flashcard> cards;
  final int index;
  final bool revealed;
  final int again;
  final int hard;
  final int good;
  final int easy;

  bool get isFinished => index >= cards.length;
  Flashcard get current => cards[index];
  int get reviewed => again + hard + good + easy;
  int get recalled => hard + good + easy;

  StudyState copyWith({
    int? index,
    bool? revealed,
    int? again,
    int? hard,
    int? good,
    int? easy,
  }) =>
      StudyState(
        cards: cards,
        index: index ?? this.index,
        revealed: revealed ?? this.revealed,
        again: again ?? this.again,
        hard: hard ?? this.hard,
        good: good ?? this.good,
        easy: easy ?? this.easy,
      );
}

class StudyNotifier extends AsyncNotifier<StudyState> {
  StudyNotifier(this.deckId);

  final String? deckId;
  bool _busy = false;

  @override
  Future<StudyState> build() async {
    final cards = await ref.read(reviewRepositoryProvider).getDueCards(
          userId: ref.read(currentUserIdProvider),
          deckId: deckId,
        );
    return StudyState(cards: cards);
  }

  void reveal() {
    final s = state.value;
    if (s == null || s.isFinished) return;
    state = AsyncData(s.copyWith(revealed: true));
  }

  Future<void> rate(Rating rating) async {
    final s = state.value;
    if (s == null || s.isFinished || !s.revealed || _busy) return;

    _busy = true;
    try {
      await ref.read(reviewRepositoryProvider).recordReview(
            userId: ref.read(currentUserIdProvider),
            card: s.current,
            rating: rating,
          );
      state = AsyncData(s.copyWith(
        index: s.index + 1,
        revealed: false,
        again: s.again + (rating == Rating.again ? 1 : 0),
        hard: s.hard + (rating == Rating.hard ? 1 : 0),
        good: s.good + (rating == Rating.good ? 1 : 0),
        easy: s.easy + (rating == Rating.easy ? 1 : 0),
      ));
    } finally {
      _busy = false;
    }
  }
}

final studyProvider = AsyncNotifierProvider.autoDispose
    .family<StudyNotifier, StudyState, String?>(StudyNotifier.new);
