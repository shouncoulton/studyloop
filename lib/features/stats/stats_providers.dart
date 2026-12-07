import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../domain/stats.dart';

final cardSnapshotsProvider = StreamProvider<List<CardSnapshot>>((ref) {
  return ref
      .watch(statsRepositoryProvider)
      .watchCardSnapshots(ref.watch(currentUserIdProvider));
});

final reviewsProvider = StreamProvider<List<ReviewRecord>>((ref) {
  return ref
      .watch(statsRepositoryProvider)
      .watchReviews(ref.watch(currentUserIdProvider));
});
