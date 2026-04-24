import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../validators.dart';
import 'app_text_field.dart';

// ---------------------------------------------------------------------------
// Step 1 — Username
// ---------------------------------------------------------------------------

class UsernameStep extends StatelessWidget {
  const UsernameStep({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return _StepScaffold(
      headline: 'Hello TIPian!\nWhat do others call you?',
      child: AppTextField(
        controller: controller,
        label: 'Username',
        icon: Icons.person_outline_rounded,
        keyboardType: TextInputType.name,
        validator: validateUsername,
        autofillHints: const [AutofillHints.username],
        textInputAction: TextInputAction.next,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Step 2 — Email
// ---------------------------------------------------------------------------

class EmailStep extends StatelessWidget {
  const EmailStep({
    super.key,
    required this.usernameController,
    required this.emailController,
  });

  final TextEditingController usernameController;
  final TextEditingController emailController;

  @override
  Widget build(BuildContext context) {
    return _StepScaffold(
      headline: 'Welcome, ${usernameController.text}!\nWhat\'s your email?',
      child: AppTextField(
        controller: emailController,
        label: 'Email address',
        icon: Icons.email_outlined,
        keyboardType: TextInputType.emailAddress,
        validator: validateEmail,
        autofillHints: const [AutofillHints.email],
        textInputAction: TextInputAction.next,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Step 3 — Phone
// ---------------------------------------------------------------------------

class PhoneStep extends StatelessWidget {
  const PhoneStep({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return _StepScaffold(
      headline: 'What\'s your\nphone number?',
      child: AppTextField(
        controller: controller,
        label: 'Phone number',
        icon: Icons.phone_outlined,
        keyboardType: TextInputType.phone,
        validator: validatePhone,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        autofillHints: const [AutofillHints.telephoneNumber],
        textInputAction: TextInputAction.next,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Step 4 — Password
// ---------------------------------------------------------------------------

class PasswordStep extends StatelessWidget {
  const PasswordStep({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return _StepScaffold(
      headline: 'Last step!\nCreate a secure password.',
      child: AppTextField(
        controller: controller,
        label: 'Password',
        icon: Icons.lock_outline_rounded,
        keyboardType: TextInputType.visiblePassword,
        isPassword: true,
        validator: validatePassword,
        autofillHints: const [AutofillHints.newPassword],
        textInputAction: TextInputAction.done,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Private shared scaffold — keeps step headline + field layout consistent.
// ---------------------------------------------------------------------------

class _StepScaffold extends StatelessWidget {
  const _StepScaffold({required this.headline, required this.child});

  final String headline;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          headline,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w700,
            fontSize: 24,
            height: 1.3,
            color: Color(0xFF1A1A2E),
          ),
        ),
        const SizedBox(height: 28),
        child,
      ],
    );
  }
}
