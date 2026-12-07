import 'package:flutter_test/flutter_test.dart';
import 'package:studyloop/core/validators.dart';

void main() {
  test('validateEmail rejects empty and malformed addresses', () {
    expect(validateEmail(null), 'Please enter your email');
    expect(validateEmail('   '), 'Please enter your email');
    expect(validateEmail('user@site'), 'Enter a valid email address');
    expect(validateEmail(' user@example.com '), isNull);
  });

  test('validateLoginPassword requires a value', () {
    expect(validateLoginPassword(''), 'Please enter your password');
    expect(validateLoginPassword('x'), isNull);
  });

  test('validateNewPassword requires at least 6 characters', () {
    expect(validateNewPassword(''), 'Please enter a password');
    expect(validateNewPassword('12345'),
        'Password must be at least 6 characters');
    expect(validateNewPassword('123456'), isNull);
  });

  test('validateConfirmPassword must match', () {
    expect(validateConfirmPassword('', 'secret1'),
        'Please confirm your password');
    expect(validateConfirmPassword('secret2', 'secret1'),
        'Passwords do not match');
    expect(validateConfirmPassword('secret1', 'secret1'), isNull);
  });
}
