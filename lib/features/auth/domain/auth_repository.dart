import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'auth_exception.dart';
import 'sign_up_form_data.dart';

/// Abstracts all Firebase Auth and Firestore user-profile operations.
abstract interface class AuthRepository {
  Future<void> signUp(SignUpFormData data);
  Future<void> signIn({required String email, required String password});
}

// ---------------------------------------------------------------------------
// Production implementation
// ---------------------------------------------------------------------------

final class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  // -------------------------------------------------------------------------
  // SIGN UP
  // -------------------------------------------------------------------------

  @override
  Future<void> signUp(SignUpFormData data) async {
    User? user;

    try {
      // STEP 1 — Create Auth user
      final credential = await _auth.createUserWithEmailAndPassword(
        email: data.email,
        password: data.password,
      );

      user = credential.user;

      if (user == null) {
        throw const UnknownAuthException(
          'Account creation failed. Please try again.',
        );
      }

      // STEP 2 — Ensure auth state is fully propagated
      await user.getIdToken(true);
      await _auth.currentUser?.reload();

      final currentUser = _auth.currentUser;

      if (currentUser == null) {
        throw const UnknownAuthException('Authentication failed after signup.');
      }

      final uid = currentUser.uid;

      // STEP 3 — Write Firestore profile
      await _firestore.collection('users').doc(uid).set({
        'username': data.username,
        'usernameLower': data.username.toLowerCase(),
        'email': data.email,
        'phone': data.phone,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    // -----------------------------------------------------------------------
    // ERROR HANDLING
    // -----------------------------------------------------------------------
    on FirebaseAuthException catch (e) {
      await _safeDeleteUser(user);
      throw _mapAuthException(e);
    } on FirebaseException catch (e) {
      await _safeDeleteUser(user);
      throw UnknownAuthException(
        e.message ?? 'Failed to save your profile. Please try again.',
      );
    } catch (_) {
      await _safeDeleteUser(user);
      throw const UnknownAuthException();
    }
  }

  // -------------------------------------------------------------------------
  // SIGN IN
  // -------------------------------------------------------------------------

  @override
  Future<void> signIn({required String email, required String password}) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
    } on FirebaseAuthException catch (e) {
      throw _mapAuthException(e);
    } catch (_) {
      throw const UnknownAuthException();
    }
  }

  // -------------------------------------------------------------------------
  // HELPERS
  // -------------------------------------------------------------------------

  Future<void> _safeDeleteUser(User? user) async {
    try {
      await user?.delete();
    } catch (_) {
      // ignore
    }
  }

  AuthException _mapAuthException(FirebaseAuthException e) {
    return switch (e.code) {
      'email-already-in-use' => const EmailAlreadyInUseException(),
      'invalid-email' => const InvalidEmailException(),
      'weak-password' => const WeakPasswordException(),
      'network-request-failed' => const NetworkException(),
      'user-not-found' || 'wrong-password' || 'invalid-credential' =>
        const UnknownAuthException('Incorrect email or password.'),
      _ => UnknownAuthException(e.message ?? 'Authentication failed.'),
    };
  }
}
