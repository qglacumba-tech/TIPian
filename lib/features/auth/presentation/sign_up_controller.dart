import 'package:flutter/foundation.dart';

import '../domain/auth_exception.dart';
import '../domain/auth_repository.dart';
import '../domain/sign_up_form_data.dart';

/// The total number of steps in the registration wizard.
const int kSignUpTotalSteps = 4;

/// Describes the status of a [SignUpController] at any point in time.
enum SignUpStatus {
  /// The user is filling in the form — nothing is in-flight.
  idle,

  /// A network operation is in progress.
  submitting,

  /// Registration completed successfully.
  success,

  /// Registration failed; see [SignUpController.errorMessage].
  failure,
}

/// State machine + business logic for the multi-step sign-up flow.
///
/// Responsibilities:
///   - Track which step (0–3) the user is on.
///   - Expose [SignUpStatus] so the UI can react declaratively.
///   - Delegate all Firebase work to [AuthRepository].
///
/// This class deliberately contains **no** Flutter widget or BuildContext
/// references so it can be unit-tested without a widget tree.
final class SignUpController extends ChangeNotifier {
  SignUpController({required AuthRepository repository})
      : _repository = repository;

  final AuthRepository _repository;

  // -------------------------------------------------------------------------
  // State
  // -------------------------------------------------------------------------

  int _currentStep = 0;
  int get currentStep => _currentStep;

  SignUpStatus _status = SignUpStatus.idle;
  SignUpStatus get status => _status;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  bool get isSubmitting => _status == SignUpStatus.submitting;
  bool get isSuccess => _status == SignUpStatus.success;

  // -------------------------------------------------------------------------
  // Step navigation
  // -------------------------------------------------------------------------

  void nextStep() {
    assert(_currentStep < kSignUpTotalSteps - 1, 'Already on last step');
    _currentStep++;
    _clearError();
    notifyListeners();
  }

  void previousStep() {
    assert(_currentStep > 0, 'Already on first step');
    _currentStep--;
    _clearError();
    notifyListeners();
  }

  // -------------------------------------------------------------------------
  // Submission
  // -------------------------------------------------------------------------

  /// Registers a new account with the supplied [data].
  ///
  /// On success, [status] becomes [SignUpStatus.success].
  /// On failure, [status] becomes [SignUpStatus.failure] and
  /// [errorMessage] is populated with a user-facing message.
  Future<void> submit(SignUpFormData data) async {
    if (_status == SignUpStatus.submitting) return;

    _status = SignUpStatus.submitting;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.signUp(data);
      _status = SignUpStatus.success;
    } on AuthException catch (e) {
      _status = SignUpStatus.failure;
      _errorMessage = e.message;
    } catch (_) {
      _status = SignUpStatus.failure;
      _errorMessage = 'An unexpected error occurred. Please try again.';
    } finally {
      notifyListeners();
    }
  }

  // -------------------------------------------------------------------------
  // Helpers
  // -------------------------------------------------------------------------

  void _clearError() {
    _errorMessage = null;
    _status = SignUpStatus.idle;
  }

  /// Resets the controller to its initial state (useful if the user
  /// navigates away and comes back).
  void reset() {
    _currentStep = 0;
    _status = SignUpStatus.idle;
    _errorMessage = null;
    notifyListeners();
  }
}
