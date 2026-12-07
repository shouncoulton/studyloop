import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../domain/deck.dart';
import '../../shared/widgets/message_state.dart';
import 'deck_form_sheet.dart';
import 'deck_providers.dart';
import 'package:go_router/go_router.dart';

class DeckListScreen extends ConsumerWidget {
  const DeckListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final decks = ref.watch(decksProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Decks')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('New deck'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search decks',
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(28))),
              ),
              onChanged: (value) =>
                  ref.read(deckSearchProvider.notifier).set(value),
            ),
          ),
          Expanded(
            child: decks.when(
              skipLoadingOnReload: true,
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) =>
                  const MessageState.error('Could not load decks'),
              data: (list) => list.isEmpty
                  ? ref.watch(deckSearchProvider).trim().isEmpty
                      ? const MessageState(
                          icon: Icons.style_outlined,
                          title: 'No decks yet',
                          message: 'Create one with the New deck button.')
                      : const MessageState(
                          icon: Icons.search_off,
                          title: 'No matching decks',
                          message: 'Try a different search.')
                  : ListView.builder(
                      padding: const EdgeInsets.only(bottom: 96),
                      itemCount: list.length,
                      itemBuilder: (context, i) =>
                          _DeckTile(deck: list[i]),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _openForm(BuildContext context, WidgetRef ref, {Deck? deck}) {
  final repo = ref.read(deckRepositoryProvider);
  final userId = ref.read(currentUserIdProvider);

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => DeckFormSheet(
      deck: deck,
      onSave: (name, description, colorValue) async {
        if (deck == null) {
          await repo.createDeck(
              userId: userId,
              name: name,
              description: description,
              colorValue: colorValue);
        } else {
          await repo.updateDeck(
              id: deck.id,
              name: name,
              description: description,
              colorValue: colorValue);
        }
      },
    ),
  );
}

Future<void> _confirmDelete(
    BuildContext context, WidgetRef ref, Deck deck) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Delete deck?'),
      content: Text('"${deck.name}" and all its cards will be deleted.'),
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
    // Looked up first: the deck's tile is removed by the delete.
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(deckRepositoryProvider).deleteDeck(deck.id);
    } catch (_) {
      messenger.showSnackBar(const SnackBar(
          content: Text('Could not delete the deck. Please try again.')));
    }
  }
}

class _DeckTile extends ConsumerWidget {
  const _DeckTile({required this.deck});

  final Deck deck;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ListTile(
        onTap: () => context.push('/decks/${deck.id}'),
        leading: CircleAvatar(
          backgroundColor: Color(deck.colorValue),
          child: Text(deck.name[0].toUpperCase(),
              style: const TextStyle(color: Colors.white)),
        ),
        title: Text(deck.name),
        subtitle: deck.description.isEmpty
            ? null
            : Text(deck.description,
                maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'edit') {
              _openForm(context, ref, deck: deck);
            } else {
              _confirmDelete(context, ref, deck);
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
