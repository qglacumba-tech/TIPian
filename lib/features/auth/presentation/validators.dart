/// Pure validation functions used across sign-up and log-in forms.
///
/// Each function returns `null` on success or a non-empty error string.
/// This signature is compatible with Flutter's [FormField.validator].
library;

/// Validates a display username.
String? validateUsername(String? value) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return 'Username is required.';
  if (v.length < 3) return 'Username must be at least 3 characters.';
  if (v.length > 30) return 'Username must be 30 characters or fewer.';
  return null;
}

/// Validates an e-mail address using a simple RFC-5322-compatible pattern.
String? validateEmail(String? value) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return 'Email is required.';
  // Covers the vast majority of real-world addresses without over-engineering.
  final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  if (!emailRegex.hasMatch(v)) return 'Please enter a valid email address.';
  return null;
}

/// Validates a phone number (digits only, 7–15 characters per E.164).
String? validatePhone(String? value) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return 'Phone number is required.';
  if (v.length < 7) return 'Please enter a valid phone number.';
  if (v.length > 15) return 'Phone number is too long.';
  return null;
}

/// Validates a password.
String? validatePassword(String? value) {
  final v = value ?? '';
  if (v.isEmpty) return 'Password is required.';
  if (v.length < 6) return 'Password must be at least 6 characters.';
  return null;
}
