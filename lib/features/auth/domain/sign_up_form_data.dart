import 'package:flutter/foundation.dart';

/// Immutable value object representing a validated sign-up payload.
///
/// Validation is done at the use-site (form layer) before constructing
/// this object, so any instance of [SignUpFormData] is guaranteed valid.
@immutable
final class SignUpFormData {
  const SignUpFormData({
    required this.username,
    required this.email,
    required this.phone,
    required this.password,
  });

  final String username;
  final String email;
  final String phone;
  final String password;

  @override
  String toString() =>
      'SignUpFormData(username: $username, email: $email, phone: $phone)';
}
