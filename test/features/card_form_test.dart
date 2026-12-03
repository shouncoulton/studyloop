import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:studyloop/features/cards/card_form.dart';

void main() {
  testWidgets('card form requires front and back before saving',
      (tester) async {
    String? front, back, tags;

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: CardForm(
          onSave: (f, b, t) async {
            front = f;
            back = b;
            tags = t;
          },
        ),
      ),
    ));

    final button = find.text('Add card');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();

    expect(find.text('Please enter the front of the card'), findsOneWidget);
    expect(find.text('Please enter the back of the card'), findsOneWidget);
    expect(front, isNull);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Mitochondria');
    await tester.enterText(fields.at(1), 'Powerhouse of the cell');
    await tester.enterText(fields.at(2), 'biology');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(front, 'Mitochondria');
    expect(back, 'Powerhouse of the cell');
    expect(tags, 'biology');
  });
}
