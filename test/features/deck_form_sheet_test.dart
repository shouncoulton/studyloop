import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:studyloop/features/decks/deck_form_sheet.dart';

void main() {
  testWidgets('deck form rejects an empty name, then saves a valid one',
      (tester) async {
    String? savedName;

    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (_) => DeckFormSheet(
                  onSave: (name, description, colorValue) async {
                    savedName = name;
                  },
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Create deck'));
    await tester.pump();
    expect(find.text('Please enter a deck name'), findsOneWidget);
    expect(savedName, isNull);

    await tester.enterText(find.byType(TextFormField).first, 'Biology');
    await tester.tap(find.text('Create deck'));
    await tester.pumpAndSettle();
    expect(savedName, 'Biology');
  });
}
