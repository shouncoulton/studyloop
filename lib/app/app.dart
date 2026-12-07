import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/sync/sync_providers.dart';
import 'router.dart';
import 'theme.dart';

class StudyLoopApp extends ConsumerWidget {
  const StudyLoopApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(autoSyncProvider);
    return MaterialApp.router(
      title: 'StudyLoop',
      theme: buildTheme(),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
