import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyloop/app/app.dart';
import 'package:studyloop/features/stats/stats_providers.dart';

void main() {
  testWidgets('app shows bottom navigation', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        cardSnapshotsProvider.overrideWith((ref) => Stream.value(const [])),
        reviewsProvider.overrideWith((ref) => Stream.value(const [])),
      ],
      child: const StudyLoopApp(),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Dashboard'), findsWidgets);
    expect(find.text('Decks'), findsOneWidget);
    expect(find.text('Stats'), findsOneWidget);
  });
}
