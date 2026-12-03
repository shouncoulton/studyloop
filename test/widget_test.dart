import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyloop/app/app.dart';

void main() {
  testWidgets('app shows bottom navigation', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: StudyLoopApp()));
    await tester.pumpAndSettle();

    expect(find.text('Dashboard'), findsWidgets);
    expect(find.text('Decks'), findsOneWidget);
    expect(find.text('Stats'), findsOneWidget);
  });
}
