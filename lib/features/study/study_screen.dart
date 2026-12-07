import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/flashcard.dart';
import '../../domain/sm2_scheduler.dart';
import '../../shared/widgets/flip_card.dart';
import '../../shared/widgets/message_state.dart';
import 'study_providers.dart';

class StudyScreen extends ConsumerWidget {
  const StudyScreen({super.key, required this.deckId});

  final String? deckId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(studyProvider(deckId));

    return Scaffold(
      appBar: AppBar(title: const Text('Study')),
      body: session.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) =>
            const MessageState.error('Could not start the session'),
        data: (s) {
          if (s.cards.isEmpty) return const _NothingDue();
          if (s.isFinished) return _Summary(state: s);
          return _SessionView(deckId: deckId, state: s);
        },
      ),
    );
  }
}

String _preview(Flashcard c, Rating r) {
  final result = schedule(
    easeFactor: c.easeFactor,
    intervalDays: c.intervalDays,
    repetitions: c.repetitions,
    rating: r,
    now: DateTime.now(),
  );
  return '${result.intervalDays}d';
}

Future<void> _rate(
    BuildContext context, StudyNotifier notifier, Rating rating) async {
  try {
    await notifier.rate(rating);
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not save the review. Please try again.')),
      );
    }
  }
}

class _SessionView extends ConsumerWidget {
  const _SessionView({required this.deckId, required this.state});

  final String? deckId;
  final StudyState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(studyProvider(deckId).notifier);
    final card = state.current;
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          LinearProgressIndicator(value: state.index / state.cards.length),
          const SizedBox(height: 8),
          Text('Card ${state.index + 1} of ${state.cards.length}'),
          const SizedBox(height: 16),
          Expanded(
            child: FlipCard(
              key: ValueKey(card.id), // new card starts on its front
              showBack: state.revealed,
              onTap: state.revealed ? null : notifier.reveal,
              front: _Face(label: 'Question', text: card.front),
              back: _Face(
                  label: 'Answer',
                  text: card.back,
                  color: scheme.primaryContainer),
            ),
          ),
          const SizedBox(height: 16),
          if (!state.revealed)
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: notifier.reveal,
                child: const Text('Show answer'),
              ),
            )
          else
            Row(
              children: [
                for (final r in Rating.values)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: _RatingButton(
                        rating: r,
                        preview: _preview(card, r),
                        onPressed: () => _rate(context, notifier, r),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Face extends StatelessWidget {
  const _Face({required this.label, required this.text, this.color});

  final String label;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox.expand(
      child: Card(
        elevation: 2,
        color: color,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(label,
                  style: theme.textTheme.labelLarge
                      ?.copyWith(color: theme.colorScheme.primary)),
              const SizedBox(height: 16),
              Flexible(
                child: SingleChildScrollView(
                  child: Text(text,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RatingButton extends StatelessWidget {
  const _RatingButton({
    required this.rating,
    required this.preview,
    required this.onPressed,
  });

  final Rating rating;
  final String preview;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (bg, fg) = switch (rating) {
      Rating.again => (scheme.errorContainer, scheme.onErrorContainer),
      Rating.hard => (scheme.tertiaryContainer, scheme.onTertiaryContainer),
      Rating.good => (scheme.primaryContainer, scheme.onPrimaryContainer),
      Rating.easy => (scheme.secondaryContainer, scheme.onSecondaryContainer),
    };

    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: fg,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      ),
      onPressed: onPressed,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(rating.label),
          Text(preview, style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.state});

  final StudyState state;

  @override
  Widget build(BuildContext context) {
    final pct = state.reviewed == 0
        ? 0
        : (state.recalled * 100 / state.reviewed).round();

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.emoji_events_outlined, size: 72),
          const SizedBox(height: 16),
          Text('Session complete',
              style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(state.reviewed == 1
              ? '1 card reviewed'
              : '${state.reviewed} cards reviewed'),
          Text('$pct% recalled'),
          const SizedBox(height: 12),
          Text(
              'Again ${state.again}  |  Hard ${state.hard}  |  Good ${state.good}  |  Easy ${state.easy}'),
          const SizedBox(height: 24),
          FilledButton(
              onPressed: () => context.pop(), child: const Text('Done')),
        ],
      ),
    );
  }
}

class _NothingDue extends StatelessWidget {
  const _NothingDue();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.check_circle_outline, size: 72),
          const SizedBox(height: 16),
          Text('Nothing due right now',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          const Text('Come back later, or add more cards.'),
          const SizedBox(height: 24),
          OutlinedButton(
              onPressed: () => context.pop(), child: const Text('Back')),
        ],
      ),
    );
  }
}
