import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../domain/entities/auth_failure.dart';

/// Converts Firebase / Google exceptions into domain [AuthFailure]s with
/// clear, non-technical messages. Raw exception text is never shown to users.
abstract final class AuthFailureMapper {
  /// Map a [FirebaseAuthException].
  static AuthFailure fromFirebaseAuth(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return const AuthFailure(
          code: AuthFailureCode.invalidEmail,
          message: 'Please enter a valid email address.',
          arabicMessage: 'يرجى إدخال بريد إلكتروني صالح.',
        );
      case 'user-not-found':
        return const AuthFailure(
          code: AuthFailureCode.userNotFound,
          message: 'No account found with this email.',
          arabicMessage: 'لم يتم العثور على حساب بهذا البريد الإلكتروني.',
        );
      case 'wrong-password':
        return const AuthFailure(
          code: AuthFailureCode.wrongPassword,
          message: 'Incorrect password. Please try again.',
          arabicMessage: 'كلمة المرور غير صحيحة. حاول مرة أخرى.',
        );
      case 'invalid-credential':
      case 'invalid-login-credentials':
        return const AuthFailure(
          code: AuthFailureCode.invalidCredential,
          message: 'Incorrect email or password. Please try again.',
          arabicMessage:
              'البريد الإلكتروني أو كلمة المرور غير صحيحة. حاول مرة أخرى.',
        );
      case 'email-already-in-use':
        return const AuthFailure(
          code: AuthFailureCode.emailAlreadyInUse,
          message: 'An account already exists with this email.',
          arabicMessage: 'يوجد حساب بهذا البريد الإلكتروني بالفعل.',
        );
      case 'weak-password':
        return const AuthFailure(
          code: AuthFailureCode.weakPassword,
          message: 'Please choose a stronger password (at least 8 characters).',
          arabicMessage: 'يرجى اختيار كلمة مرور أقوى (8 أحرف على الأقل).',
        );
      case 'user-disabled':
        return const AuthFailure(
          code: AuthFailureCode.userDisabled,
          message: 'This account has been disabled.',
          arabicMessage: 'تم تعطيل هذا الحساب.',
        );
      case 'too-many-requests':
        return const AuthFailure(
          code: AuthFailureCode.tooManyRequests,
          message: 'Too many attempts. Please try again later.',
          arabicMessage: 'محاولات كثيرة. حاول مرة أخرى لاحقًا.',
        );
      case 'operation-not-allowed':
        return const AuthFailure(
          code: AuthFailureCode.operationNotAllowed,
          message: 'This sign-in method is not enabled.',
          arabicMessage: 'طريقة تسجيل الدخول هذه غير مفعّلة.',
        );
      case 'account-exists-with-different-credential':
        return const AuthFailure(
          code: AuthFailureCode.accountExistsWithDifferentCredential,
          message:
              'An account already exists with this email using a '
              'different sign-in method.',
          arabicMessage:
              'يوجد حساب بهذا البريد الإلكتروني بطريقة تسجيل دخول مختلفة.',
        );
      case 'requires-recent-login':
        return const AuthFailure(
          code: AuthFailureCode.requiresRecentLogin,
          message: 'Please sign in again to complete this action.',
          arabicMessage: 'يرجى تسجيل الدخول مرة أخرى لإتمام هذا الإجراء.',
        );
      case 'network-request-failed':
        return const AuthFailure(
          code: AuthFailureCode.networkRequestFailed,
          message: 'Network error. Please check your connection and try again.',
          arabicMessage: 'خطأ في الشبكة. تحقق من اتصالك وحاول مرة أخرى.',
        );
      // Web Google popup flows surface FirebaseAuthException codes.
      case 'popup-closed-by-user':
      case 'cancelled-popup-request':
      case 'web-context-cancelled':
        return const AuthFailure(
          code: AuthFailureCode.popupClosedByUser,
          message: 'Sign-in was cancelled.',
          arabicMessage: 'تم إلغاء تسجيل الدخول.',
        );
      case 'popup-blocked':
        return const AuthFailure(
          code: AuthFailureCode.popupBlocked,
          message: 'The sign-in popup was blocked by your browser.',
          arabicMessage: 'تم حظر نافذة تسجيل الدخول من متصفحك.',
        );
      default:
        return const AuthFailure(
          code: AuthFailureCode.unknown,
          message: 'Authentication failed. Please try again.',
          arabicMessage: 'فشلت المصادقة. حاول مرة أخرى.',
        );
    }
  }

  /// Map a [GoogleSignInException] (google_sign_in 7.x).
  static AuthFailure fromGoogleSignIn(GoogleSignInException e) {
    switch (e.code) {
      case GoogleSignInExceptionCode.canceled:
        return const AuthFailure(
          code: AuthFailureCode.cancelled,
          message: 'Sign-in was cancelled.',
          arabicMessage: 'تم إلغاء تسجيل الدخول.',
        );
      case GoogleSignInExceptionCode.interrupted:
      case GoogleSignInExceptionCode.uiUnavailable:
        return const AuthFailure(
          code: AuthFailureCode.cancelled,
          message: 'Sign-in was interrupted. Please try again.',
          arabicMessage: 'تمت مقاطعة تسجيل الدخول. حاول مرة أخرى.',
        );
      case GoogleSignInExceptionCode.clientConfigurationError:
      case GoogleSignInExceptionCode.providerConfigurationError:
        return const AuthFailure(
          code: AuthFailureCode.googleConfigurationError,
          message:
              'Google Sign-In is not configured on this device. '
              'Please contact support.',
          arabicMessage: 'تسجيل الدخول عبر Google غير مُعَدّ على هذا الجهاز.',
        );
      case GoogleSignInExceptionCode.userMismatch:
      case GoogleSignInExceptionCode.unknownError:
        return const AuthFailure(
          code: AuthFailureCode.googleProviderError,
          message: 'Google Sign-In failed. Please try again.',
          arabicMessage: 'فشل تسجيل الدخول عبر Google. حاول مرة أخرى.',
        );
    }
  }

  /// Map any unexpected error to a generic [AuthFailure].
  static AuthFailure unknown(Object? error) {
    if (error is AuthFailure) return error;
    return const AuthFailure(
      code: AuthFailureCode.unknown,
      message: 'Something went wrong. Please try again.',
      arabicMessage: 'حدث خطأ غير متوقع. حاول مرة أخرى.',
    );
  }
}
