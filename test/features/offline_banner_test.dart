import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:studyloop/data/sync/sync_status.dart';
import 'package:studyloop/features/sync/sync_widgets.dart';

void main() {
  Future<void> pump(WidgetTester tester, {required bool online}) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        onlineProvider.overrideWith((ref) => Stream.value(online)),
      ],
      child: const MaterialApp(home: Scaffold(body: OfflineBanner())),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('offline banner shows only without a connection', (tester) async {
    await pump(tester, online: false);
    expect(find.textContaining('You are offline'), findsOneWidget);
  });

  testWidgets('no banner when online', (tester) async {
    await pump(tester, online: true);
    expect(find.textContaining('You are offline'), findsNothing);
  });
}
