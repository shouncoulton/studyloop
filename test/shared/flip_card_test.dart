import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyloop/shared/widgets/flip_card.dart';

void main() {
  testWidgets('flip card shows the back once flipped', (tester) async {
    Widget build(bool showBack) => Directionality(
          textDirection: TextDirection.ltr,
          child: FlipCard(
            showBack: showBack,
            front: const Text('front'),
            back: const Text('back'),
          ),
        );

    await tester.pumpWidget(build(false));
    expect(find.text('front'), findsOneWidget);
    expect(find.text('back'), findsNothing);

    await tester.pumpWidget(build(true));
    await tester.pumpAndSettle();
    expect(find.text('back'), findsOneWidget);
    expect(find.text('front'), findsNothing);
  });
}
