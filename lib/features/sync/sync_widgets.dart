import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../data/sync/sync_providers.dart';
import '../../data/sync/sync_status.dart';

class OfflineBanner extends ConsumerWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final online = ref.watch(onlineProvider).value ?? true;
    if (online) return const SizedBox.shrink();

    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Icon(Icons.wifi_off, size: 18, color: scheme.onErrorContainer),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'You are offline. Changes are saved on this device.',
                style: TextStyle(color: scheme.onErrorContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shows the sync state; tapping it explains the state and tries again.
class SyncStatusButton extends ConsumerWidget {
  const SyncStatusButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (:status, :count) = ref.watch(syncStatusProvider);

    final (icon, message) = switch (status) {
      SyncStatus.synced => (Icons.cloud_done_outlined, 'All changes synced'),
      SyncStatus.pending => (
          Icons.cloud_upload_outlined,
          'Changes waiting to sync: $count'
        ),
      SyncStatus.failed => (
          Icons.sync_problem,
          'Sync failed. Changes waiting: $count'
        ),
    };

    return IconButton(
      tooltip: message,
      icon: Badge(
        isLabelVisible: count > 0,
        label: Text('$count'),
        child: Icon(icon),
      ),
      onPressed: () {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
        ref.read(syncServiceProvider).sync(ref.read(currentUserIdProvider));
      },
    );
  }
}
