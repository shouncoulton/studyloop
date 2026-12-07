import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/stats.dart';
import '../../shared/widgets/message_state.dart';
import '../../shared/widgets/stat_tile.dart';
import 'stats_charts.dart';
import 'stats_providers.dart';

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cards = ref.watch(cardSnapshotsProvider);
    final reviews = ref.watch(reviewsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Statistics')),
      body: cards.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) =>
            const MessageState.error('Could not load statistics'),
        data: (c) => reviews.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) =>
            const MessageState.error('Could not load statistics'),
          data: (r) => _StatsContent(cards: c, reviews: r),
        ),
      ),
    );
  }
}

class _StatsContent extends StatelessWidget {
  const _StatsContent({required this.cards, required this.reviews});

  final List<CardSnapshot> cards;
  final List<ReviewRecord> reviews;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final now = DateTime.now();

    final counts = countCards(cards, now);
    final week = lastDays(reviews, now, 7);
    final accuracy = overallAccuracy(reviews);
    final hasWeekData = week.any((d) => d.reviews > 0);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: StatTile(
                icon: Icons.percent,
                value: accuracy == null ? '-' : '${accuracy.round()}%',
                label: 'accuracy',
              ),
            ),
            Expanded(
              child: StatTile(
                icon: Icons.task_alt,
                value: '${reviews.length}',
                label: 'total reviews',
              ),
            ),
          ],
        ),
        _Section(
          title: 'Reviews per day (last 7 days)',
          child: hasWeekData
              ? SizedBox(
                  height: 180,
                  child: ReviewsBarChart(days: week, color: scheme.primary))
              : const _NoData(),
        ),
        _Section(
          title: 'Accuracy (last 7 days)',
          child: hasWeekData
              ? SizedBox(
                  height: 180,
                  child:
                      AccuracyLineChart(days: week, color: scheme.tertiary))
              : const _NoData(),
        ),
        _Section(
          title: 'Card maturity',
          child: Column(
            children: [
              _MaturityRow(
                  label: 'New', count: counts.newCards, total: counts.total),
              _MaturityRow(
                  label: 'Learning',
                  count: counts.learning,
                  total: counts.total),
              _MaturityRow(
                  label: 'Mature (21+ days)',
                  count: counts.mature,
                  total: counts.total),
            ],
          ),
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _NoData extends StatelessWidget {
  const _NoData();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 24),
      child: Center(child: Text('Study some cards to see this chart.')),
    );
  }
}

class _MaturityRow extends StatelessWidget {
  const _MaturityRow(
      {required this.label, required this.count, required this.total});

  final String label;
  final int count;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [Text(label), Text('$count')],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: total == 0 ? 0 : count / total,
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
          ),
        ],
      ),
    );
  }
}
