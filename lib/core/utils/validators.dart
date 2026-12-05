/// Reusable form-field validators.
abstract final class Validators {
  /// Simple, permissive email check sufficient for client-side validation.
  static final RegExp _emailRegex = RegExp(
    r"^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$",
  );

  /// Returns an error string, or `null` when [value] is a non-empty,
  /// well-formed email address.
  static String? email(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Please enter your email address.';
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Please enter a valid email address.';
    }
    return null;
  }

  /// Returns an error string, or `null` when [value] is a password of at
  /// least [minLength] characters.
  static String? password(String? value, {int minLength = 8}) {
    final trimmed = value ?? '';
    if (trimmed.isEmpty) {
      return 'Please enter your password.';
    }
    if (trimmed.length < minLength) {
      return 'Password must be at least $minLength characters.';
    }
    return null;
  }

  /// Returns an error string, or `null` when [value] matches [password].
  static String? confirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password.';
    }
    if (value != password) {
      return 'Passwords do not match.';
    }
    return null;
  }
}
