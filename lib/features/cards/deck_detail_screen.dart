import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../domain/flashcard.dart';
import '../../shared/widgets/message_state.dart';
import '../decks/deck_providers.dart';
import 'card_providers.dart';

class DeckDetailScreen extends ConsumerWidget {
  const DeckDetailScreen({super.key, required this.deckId});

  final String deckId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deck = ref.watch(deckByIdProvider(deckId));
    final cards = ref.watch(cardsProvider(deckId));
    final title = switch (deck) {
      AsyncData(:final value) => value?.name ?? 'Deck',
      _ => 'Deck',
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: 'Study this deck',
            icon: const Icon(Icons.play_circle_outline),
            onPressed: () => context.push('/decks/$deckId/study'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/decks/$deckId/cards/new'),
        icon: const Icon(Icons.add),
        label: const Text('Add card'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search cards or tags',
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(28))),
              ),
              onChanged: (v) => ref.read(cardSearchProvider.notifier).set(v),
            ),
          ),
          Expanded(
            child: cards.when(
              skipLoadingOnReload: true,
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) =>
                  const MessageState.error('Could not load cards'),
              data: (list) => list.isEmpty
                  ? ref.watch(cardSearchProvider).trim().isEmpty
                      ? const MessageState(
                          icon: Icons.note_add_outlined,
                          title: 'No cards yet',
                          message: 'Add one with the Add card button.')
                      : const MessageState(
                          icon: Icons.search_off,
                          title: 'No matching cards',
                          message: 'Try a different search.')
                  : ListView.builder(
                      padding: const EdgeInsets.only(bottom: 96),
                      itemCount: list.length,
                      itemBuilder: (context, i) =>
                          _CardTile(card: list[i], deckId: deckId),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CardTile extends ConsumerWidget {
  const _CardTile({required this.card, required this.deckId});

  final Flashcard card;
  final String deckId;

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete card?'),
        content: Text('"${card.front}" will be deleted.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed == true) {
      if (!context.mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      try {
        await ref.read(cardRepositoryProvider).deleteCard(card.id);
      } catch (_) {
        messenger.showSnackBar(const SnackBar(
            content: Text('Could not delete the card. Please try again.')));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ListTile(
        onTap: () => context.push('/decks/$deckId/cards/${card.id}/edit'),
        title: Text(card.front, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(card.back, maxLines: 2, overflow: TextOverflow.ellipsis),
            if (card.tagList.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(card.tagList.map((t) => '#$t').join('  '),
                    style: Theme.of(context).textTheme.labelSmall),
              ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'edit') {
              context.push('/decks/$deckId/cards/${card.id}/edit');
            } else {
              _confirmDelete(context, ref);
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit', child: Text('Edit')),
            PopupMenuItem(value: 'delete', child: Text('Delete')),
          ],
        ),
      ),
    );
  }
}
