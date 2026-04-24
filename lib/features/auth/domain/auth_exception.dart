/// Typed domain-level authentication failures.
///
/// Keeps UI and business logic decoupled from Firebase internals.
/// Each variant carries a human-readable [message] safe to show in the UI.
sealed class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => 'AuthException($message)';
}

/// The supplied e-mail address is already registered.
final class EmailAlreadyInUseException extends AuthException {
  const EmailAlreadyInUseException()
    : super('This email is already registered. Please log in instead.');
}

/// The e-mail address is syntactically invalid.
final class InvalidEmailException extends AuthException {
  const InvalidEmailException() : super('Please enter a valid email address.');
}

/// The chosen password does not meet the minimum strength requirements.
final class WeakPasswordException extends AuthException {
  const WeakPasswordException()
    : super('Password must be at least 6 characters.');
}

/// A network or transient Firebase error occurred.
final class NetworkException extends AuthException {
  const NetworkException()
    : super('A network error occurred. Please check your connection.');
}

/// Catch-all for unexpected failures.
final class UnknownAuthException extends AuthException {
  const UnknownAuthException([super.message = 'An unexpected error occurred.']);
}
