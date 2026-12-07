import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../shared/widgets/message_state.dart';
import 'card_form.dart';
import 'card_providers.dart';

class CardFormScreen extends ConsumerWidget {
  const CardFormScreen({super.key, required this.deckId, this.cardId});

  final String deckId;
  final String? cardId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(cardRepositoryProvider);
    final dictionary = ref.read(dictionaryClientProvider);

    if (cardId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('New card')),
        body: CardForm(
          onLookUp: dictionary.lookUp,
          onSave: (front, back, tags) async {
            await repo.createCard(
              userId: ref.read(currentUserIdProvider),
              deckId: deckId,
              front: front,
              back: back,
              tags: tags,
            );
            if (context.mounted) Navigator.of(context).maybePop();
          },
        ),
      );
    }

    final card = ref.watch(cardByIdProvider(cardId!));
    return Scaffold(
      appBar: AppBar(title: const Text('Edit card')),
      body: card.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const MessageState.error('Could not load the card'),
        data: (c) {
          if (c == null) return const Center(child: Text('Card not found'));
          return CardForm(
            isEditing: true,
            onLookUp: dictionary.lookUp,
            initialFront: c.front,
            initialBack: c.back,
            initialTags: c.tags.replaceAll(',', ', '),
            onSave: (front, back, tags) async {
              await repo.updateCard(
                  id: c.id, front: front, back: back, tags: tags);
              if (context.mounted) Navigator.of(context).maybePop();
            },
          );
        },
      ),
    );
  }
}
