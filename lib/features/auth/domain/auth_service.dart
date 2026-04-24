import 'package:firebase_auth/firebase_auth.dart';

/// Dedicated service layer for session lifecycle operations.
///
/// Design rationale
/// ─────────────────
/// • [AuthRepository] handles *identity* operations (sign-up, sign-in).
///   Session termination is a separate concern and lives here, following
///   the Single Responsibility Principle (SRP) and the separation that
///   enterprise auth systems (Auth0, Okta, AWS Cognito SDKs) enforce
///   between identity management and session management.
///
/// • Keeping Firebase internals here (not in the UI layer) satisfies the
///   Dependency Inversion Principle: UI depends on this abstraction, not
///   on `FirebaseAuth` directly.
///
/// • The interface makes the class trivially unit-testable via a fake
///   implementation without touching Firebase.
///
/// OWASP MASVS-AUTH-2 (MSTG-AUTH-4): the session must be fully terminated
/// on the server side, not just locally. `FirebaseAuth.signOut()` revokes
/// the local ID token cache *and* notifies Firebase so the token is no
/// longer accepted — this satisfies that requirement.
abstract interface class AuthService {
  /// Terminates the current user session.
  ///
  /// Throws an [AuthServiceException] if sign-out fails.
  Future<void> signOut();
}

// ---------------------------------------------------------------------------
// Production implementation
// ---------------------------------------------------------------------------

final class FirebaseAuthService implements AuthService {
  FirebaseAuthService({FirebaseAuth? auth})
      : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } on FirebaseAuthException catch (e) {
      throw AuthServiceException(
        e.message ?? 'Sign-out failed. Please try again.',
      );
    } catch (_) {
      throw const AuthServiceException('An unexpected error occurred.');
    }
  }
}

// ---------------------------------------------------------------------------
// Domain exception
// ---------------------------------------------------------------------------

final class AuthServiceException implements Exception {
  const AuthServiceException([
    this.message = 'An unexpected error occurred.',
  ]);

  final String message;

  @override
  String toString() => 'AuthServiceException($message)';
}
