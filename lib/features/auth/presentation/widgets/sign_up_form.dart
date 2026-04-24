import 'package:flutter/material.dart';

import '../../domain/sign_up_form_data.dart';
import '../sign_up_controller.dart';
import 'sign_up_steps.dart';

/// The multi-step registration wizard.
///
/// This widget owns the form state (controllers, GlobalKey) and delegates
/// all business logic to [SignUpController]. It contains zero Firebase
/// or repository code.
class SignUpForm extends StatefulWidget {
  const SignUpForm({
    super.key,
    required this.controller,
    required this.onSuccess,
  });

  /// The controller that manages step navigation and submission state.
  final SignUpController controller;

  /// Called once after [SignUpController.status] transitions to
  /// [SignUpStatus.success]. The parent screen handles navigation.
  final VoidCallback onSuccess;

  @override
  State<SignUpForm> createState() => _SignUpFormState();
}

class _SignUpFormState extends State<SignUpForm> {
  static const Color _accentBlue = Color(0xFF41A0EB);

  final _formKey = GlobalKey<FormState>();

  // One controller per step field.
  final _usernameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerUpdate);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerUpdate);
    _usernameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _onControllerUpdate() {
    if (!mounted) return;

    // Trigger success callback from the listener rather than inside
    // setState to keep the navigation logic out of the build phase.
    if (widget.controller.isSuccess) {
      widget.onSuccess();
      return;
    }

    // Show failure snackbar.
    final error = widget.controller.errorMessage;
    if (widget.controller.status == SignUpStatus.failure &&
        error != null &&
        error.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      );
    }

    setState(() {});
  }

  // -------------------------------------------------------------------------
  // Step content
  // -------------------------------------------------------------------------

  Widget _buildCurrentStep(int step) {
    return switch (step) {
      0 => UsernameStep(controller: _usernameCtrl),
      1 => EmailStep(
        usernameController: _usernameCtrl,
        emailController: _emailCtrl,
      ),
      2 => PhoneStep(controller: _phoneCtrl),
      3 => PasswordStep(controller: _passwordCtrl),
      _ => UsernameStep(controller: _usernameCtrl),
    };
  }

  // -------------------------------------------------------------------------
  // Actions
  // -------------------------------------------------------------------------

  void _advance() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final ctrl = widget.controller;
    if (ctrl.currentStep < kSignUpTotalSteps - 1) {
      ctrl.nextStep();
    } else {
      final data = SignUpFormData(
        username: _usernameCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        password: _passwordCtrl.text,
      );
      ctrl.submit(data);
    }
  }

  void _back() => widget.controller.previousStep();

  // -------------------------------------------------------------------------
  // Build
  // -------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final step = ctrl.currentStep;
    final isLast = step == kSignUpTotalSteps - 1;
    final isSubmitting = ctrl.isSubmitting;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Progress bar
          _ProgressIndicator(step: step, totalSteps: kSignUpTotalSteps),
          const SizedBox(height: 12),

          // Step label
          Text(
            'Step ${step + 1} of $kSignUpTotalSteps',
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: _accentBlue,
            ),
          ),
          const SizedBox(height: 20),

          // Animated step content with slide transition
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            transitionBuilder: (child, animation) {
              final slide =
                  Tween<Offset>(
                    begin: const Offset(0.08, 0),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(parent: animation, curve: Curves.easeOut),
                  );
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(position: slide, child: child),
              );
            },
            child: KeyedSubtree(
              key: ValueKey<int>(step),
              child: _buildCurrentStep(step),
            ),
          ),
          const SizedBox(height: 32),

          // Navigation buttons
          Row(
            children: [
              if (step > 0) ...[
                Expanded(
                  child: _SecondaryButton(
                    label: 'Back',
                    onPressed: isSubmitting ? null : _back,
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: _PrimaryButton(
                  label: isLast ? 'Create Account' : 'Continue',
                  isLoading: isSubmitting,
                  onPressed: isSubmitting ? null : _advance,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Private sub-widgets (scoped to this file)
// ---------------------------------------------------------------------------

class _ProgressIndicator extends StatelessWidget {
  const _ProgressIndicator({required this.step, required this.totalSteps});

  final int step;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: LinearProgressIndicator(
        value: (step + 1) / totalSteps,
        backgroundColor: Colors.grey.shade200,
        color: const Color(0xFFFFC50D),
        minHeight: 5,
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    required this.label,
    required this.isLoading,
    required this.onPressed,
  });

  final String label;
  final bool isLoading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFFFFC50D),
        disabledBackgroundColor: Colors.grey.shade300,
        foregroundColor: Colors.white,
        minimumSize: const Size(double.infinity, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        elevation: 0,
      ),
      child: isLoading
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            )
          : Text(
              label,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
            ),
    );
  }
}

class _SecondaryButton extends StatelessWidget {
  const _SecondaryButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF41A0EB),
        side: const BorderSide(color: Color(0xFF41A0EB)),
        minimumSize: const Size(double.infinity, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontFamily: 'Poppins',
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
      ),
    );
  }
}
