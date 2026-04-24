import 'package:flutter/foundation.dart';

import '../domain/auth_exception.dart';
import '../domain/auth_repository.dart';

enum LoginStatus { idle, submitting, success, failure }

/// State machine for the login flow.
///
/// Intentionally mirrors [SignUpController]'s structure for consistency.
final class LoginController extends ChangeNotifier {
  LoginController({required AuthRepository repository})
      : _repository = repository;

  final AuthRepository _repository;

  LoginStatus _status = LoginStatus.idle;
  LoginStatus get status => _status;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  bool get isSubmitting => _status == LoginStatus.submitting;
  bool get isSuccess => _status == LoginStatus.success;

  Future<void> submit({
    required String email,
    required String password,
  }) async {
    if (_status == LoginStatus.submitting) return;

    _status = LoginStatus.submitting;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.signIn(email: email, password: password);
      _status = LoginStatus.success;
    } on AuthException catch (e) {
      _status = LoginStatus.failure;
      _errorMessage = e.message;
    } catch (_) {
      _status = LoginStatus.failure;
      _errorMessage = 'An unexpected error occurred. Please try again.';
    } finally {
      notifyListeners();
    }
  }
}
