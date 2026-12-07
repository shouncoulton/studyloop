enum ErrorType { network, auth, server, notFound, unknown }

class AppException implements Exception {
  const AppException(this.message, {this.type = ErrorType.unknown, this.code});

  final String message;
  final ErrorType type;
  final String? code;

  @override
  String toString() => message;
}

AppException authException(String code) {
  final (message, type) = switch (code) {
    'invalid-email' => ('That email address is not valid.', ErrorType.auth),
    'user-disabled' => ('This account has been disabled.', ErrorType.auth),
    'user-not-found' ||
    'wrong-password' ||
    'invalid-credential' =>
      ('Incorrect email or password.', ErrorType.auth),
    'email-already-in-use' =>
      ('An account with this email already exists.', ErrorType.auth),
    'weak-password' =>
      ('That password is too weak. Use at least 6 characters.', ErrorType.auth),
    'network-request-failed' => (
        'No internet connection. Check your connection and try again.',
        ErrorType.network
      ),
    'too-many-requests' =>
      ('Too many attempts. Please wait a moment and try again.', ErrorType.auth),
    _ => ('Something went wrong. Please try again.', ErrorType.unknown),
  };
  return AppException(message, type: type, code: code);
}
