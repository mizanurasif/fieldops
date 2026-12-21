// Form validators: each returns an error message, or null when the value is OK.

final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

String? validateEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return 'Enter your email';
  if (!_emailPattern.hasMatch(email)) return 'Enter a valid email';
  return null;
}

String? validateUserName(String? value) {
  if (value == null || value.trim().isEmpty) return 'Enter your username';
  return null;
}

/// Login only checks that something was typed. The length rule is for new
/// passwords.
String? validateLoginPassword(String? value) {
  if (value == null || value.isEmpty) return 'Enter your password';
  return null;
}

String? validateNewPassword(String? value) {
  if (value == null || value.isEmpty) return 'Enter a password';
  if (value.length < 8) return 'Use at least 8 characters';
  return null;
}
