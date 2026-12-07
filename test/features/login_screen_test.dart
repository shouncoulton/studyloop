import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:studyloop/data/providers.dart';
import 'package:studyloop/data/repositories/auth_repository.dart';
import 'package:studyloop/features/auth/login_screen.dart';

class MockFirebaseAuth extends Mock implements FirebaseAuth {}

void main() {
  late MockFirebaseAuth auth;

  setUp(() => auth = MockFirebaseAuth());

  Widget app() => ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWith((ref) => AuthRepository(auth)),
        ],
        child: const MaterialApp(home: LoginScreen()),
      );

  testWidgets('empty form shows validation errors and does not call Firebase',
      (tester) async {
    await tester.pumpWidget(app());

    await tester.tap(find.text('Log in'));
    await tester.pump();

    expect(find.text('Please enter your email'), findsOneWidget);
    expect(find.text('Please enter your password'), findsOneWidget);
    verifyNever(() => auth.signInWithEmailAndPassword(
        email: any(named: 'email'), password: any(named: 'password')));
  });

  testWidgets('wrong password shows a friendly error message', (tester) async {
    when(() => auth.signInWithEmailAndPassword(
          email: any(named: 'email'),
          password: any(named: 'password'),
        )).thenAnswer(
        (_) async => throw FirebaseAuthException(code: 'invalid-credential'));

    await tester.pumpWidget(app());
    await tester.enterText(find.byType(TextFormField).at(0), 'a@b.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'wrongpass');
    await tester.tap(find.text('Log in'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Incorrect email or password.'), findsOneWidget);
  });
}
