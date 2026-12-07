import 'package:flutter_test/flutter_test.dart';
import 'package:studyloop/core/app_exception.dart';

void main() {
  test('wrong credentials map to one friendly message', () {
    for (final code in ['user-not-found', 'wrong-password', 'invalid-credential']) {
      final e = authException(code);
      expect(e.message, 'Incorrect email or password.');
      expect(e.type, ErrorType.auth);
      expect(e.code, code);
    }
  });

  test('network failure is reported as a network error', () {
    final e = authException('network-request-failed');
    expect(e.type, ErrorType.network);
    expect(e.message, contains('No internet connection'));
  });

  test('unknown codes get a generic message', () {
    final e = authException('something-new');
    expect(e.type, ErrorType.unknown);
  });
}
