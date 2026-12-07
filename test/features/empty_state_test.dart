import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:studyloop/features/decks/deck_list_screen.dart';
import 'package:studyloop/features/decks/deck_providers.dart';

void main() {
  testWidgets('empty list and empty search show different messages',
      (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        decksProvider.overrideWith((ref) => Stream.value(const [])),
      ],
      child: const MaterialApp(home: DeckListScreen()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('No decks yet'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('No matching decks'), findsOneWidget);
  });
}
