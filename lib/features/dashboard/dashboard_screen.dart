import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/stats.dart';
import '../../shared/widgets/message_state.dart';
import '../../shared/widgets/progress_ring.dart';
import '../../shared/widgets/stat_tile.dart';
import '../../shared/widgets/streak_heatmap.dart';
import '../stats/stats_providers.dart';
import '../sync/sync_widgets.dart';
import '../../data/providers.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cards = ref.watch(cardSnapshotsProvider);
    final reviews = ref.watch(reviewsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          const SyncStatusButton(),
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: () => _confirmLogout(context, ref),
          ),
        ],
      ),
      body: cards.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) =>
            const MessageState.error('Could not load dashboard'),
        data: (c) => reviews.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) =>
            const MessageState.error('Could not load dashboard'),
          data: (r) => _DashboardContent(cards: c, reviews: r),
        ),
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({required this.cards, required this.reviews});

  final List<CardSnapshot> cards;
  final List<ReviewRecord> reviews;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final now = DateTime.now();

    final counts = countCards(cards, now);
    final perDay = reviewsPerDay(reviews);
    final reviewedToday = perDay[dateOnly(now)] ?? 0;
    final streak = currentStreak(perDay.keys, now);

    final planned = reviewedToday + counts.dueToday;
    final progress = planned == 0 ? 0.0 : reviewedToday / planned;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                ProgressRing(
                  progress: progress,
                  color: scheme.primary,
                  trackColor: scheme.surfaceContainerHighest,
                  size: 112,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('${counts.dueToday}',
                          style: theme.textTheme.headlineMedium),
                      Text('due', style: theme.textTheme.labelMedium),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Today', style: theme.textTheme.titleMedium),
                      Text('$reviewedToday reviewed'),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: counts.dueToday == 0
                            ? null
                            : () => context.push('/study'),
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('Study due cards'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: StatTile(
                icon: Icons.local_fire_department,
                value: '$streak',
                label: streak == 1 ? 'day streak' : 'day streak',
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
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Last 12 weeks', style: theme.textTheme.titleMedium),
                const SizedBox(height: 12),
                StreakHeatmap(
                  counts: perDay,
                  color: scheme.primary,
                  emptyColor: scheme.surfaceContainerHighest,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Log out?'),
      content: const Text('Your data stays safe on this device and in the cloud.'),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel')),
        FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Log out')),
      ],
    ),
  );
  if (confirmed == true) {
    await ref.read(authRepositoryProvider).signOut();
  }
}
