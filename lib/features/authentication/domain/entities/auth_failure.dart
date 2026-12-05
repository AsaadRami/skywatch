/// Stable, user-facing authentication failure.
///
/// Raw Firebase / Google exceptions are mapped to [AuthFailure]; callers
/// should never surface technical exception text to users.
class AuthFailure implements Exception {
  const AuthFailure({
    required this.code,
    required this.message,
    this.arabicMessage,
  });

  /// Stable machine-readable category.
  final AuthFailureCode code;

  /// Clear, non-technical English message.
  final String message;

  /// Optional clear Arabic message (Arabic/English-friendly error handling).
  final String? arabicMessage;

  /// Best message for the current [localeLanguageCode] (`ar` -> Arabic).
  String localizedMessage(String localeLanguageCode) {
    if (localeLanguageCode.toLowerCase().startsWith('ar') &&
        (arabicMessage?.trim().isNotEmpty ?? false)) {
      return arabicMessage!;
    }
    return message;
  }

  @override
  String toString() => 'AuthFailure(code: $code, message: $message)';
}

/// Common authentication failure categories.
enum AuthFailureCode {
  invalidEmail,
  userNotFound,
  wrongPassword,
  invalidCredential,
  emailAlreadyInUse,
  weakPassword,
  userDisabled,
  tooManyRequests,
  operationNotAllowed,
  accountExistsWithDifferentCredential,
  requiresRecentLogin,
  networkRequestFailed,
  cancelled,
  popupBlocked,
  popupClosedByUser,
  googleConfigurationError,
  googleProviderError,
  missingIdToken,
  unknown,
}

/// Maps a repository error into a user-friendly [String] message.
extension AuthFailureMessage on Object? {
  String toUserMessage(String localeLanguageCode) {
    final self = this;
    if (self is AuthFailure) return self.localizedMessage(localeLanguageCode);
    return _unknownAuthMessage(localeLanguageCode);
  }
}

String _unknownAuthMessage(String localeLanguageCode) {
  if (localeLanguageCode.toLowerCase().startsWith('ar')) {
    return 'حدث خطأ غير متوقع. حاول مرة أخرى.';
  }
  return 'Something went wrong. Please try again.';
}
