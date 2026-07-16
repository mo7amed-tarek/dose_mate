import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:hive/hive.dart';

/// Converts any exception to a user-friendly Arabic message.
/// Use this across all cubits, repositories, and UI layers.
class AppErrorMessages {
  AppErrorMessages._();

  static String fromException(Object e) {
    // ─── Firebase Auth ────────────────────────────────────────────
    if (e is FirebaseAuthException) {
      return _fromFirebaseAuth(e);
    }

    // ─── Firestore ────────────────────────────────────────────────
    if (e is FirebaseException) {
      return _fromFirebase(e);
    }

    // ─── Platform (Camera / Gallery / Permissions) ────────────────
    if (e is PlatformException) {
      return _fromPlatform(e);
    }

    // ─── Hive local storage ───────────────────────────────────────
    if (e is HiveError) {
      return 'حدث خطأ في قاعدة البيانات المحلية. يرجى إعادة تشغيل التطبيق.';
    }

    // ─── Network / Socket ─────────────────────────────────────────
    if (e is SocketException) {
      return 'لا يوجد اتصال بالإنترنت. يرجى التحقق من اتصالك ثم المحاولة مرة أخرى.';
    }

    // ─── String-based fallback (from toString / rethrown errors) ──
    return fromString(e.toString());
  }

  /// Use this when the error is already a String (legacy catch blocks).
  static String fromString(String error) {
    // Firebase Auth codes
    if (error.contains('user-not-found') ||
        error.contains('invalid-credential') ||
        error.contains('wrong-password')) {
      return 'البريد الإلكتروني أو كلمة المرور غير صحيحة.';
    }
    if (error.contains('email-already-in-use')) {
      return 'البريد الإلكتروني مستخدم بالفعل. يرجى تسجيل الدخول أو استخدام بريد آخر.';
    }
    if (error.contains('weak-password')) {
      return 'كلمة المرور ضعيفة. يجب أن تكون 6 أحرف على الأقل.';
    }
    if (error.contains('invalid-email')) {
      return 'صيغة البريد الإلكتروني غير صحيحة.';
    }
    if (error.contains('too-many-requests')) {
      return 'تم تجاوز عدد المحاولات المسموح به. يرجى الانتظار قليلاً ثم المحاولة مرة أخرى.';
    }
    if (error.contains('user-disabled')) {
      return 'هذا الحساب معطّل. يرجى التواصل مع الدعم الفني.';
    }
    if (error.contains('network-request-failed') ||
        error.contains('SocketException') ||
        error.contains('Failed host lookup')) {
      return 'لا يوجد اتصال بالإنترنت. يرجى التحقق من اتصالك ثم المحاولة مرة أخرى.';
    }
    if (error.contains('account-exists-with-different-credential')) {
      return 'هذا البريد الإلكتروني مسجل مسبقاً بطريقة تسجيل دخول مختلفة.';
    }
    if (error.contains('operation-not-allowed')) {
      return 'طريقة تسجيل الدخول هذه غير مفعّلة. يرجى التواصل مع الدعم الفني.';
    }
    if (error.contains('popup-closed-by-user') ||
        error.contains('sign_in_aborted') ||
        error.contains('canceled') ||
        error.contains('sign_in_cancelled')) {
      return 'تم إلغاء تسجيل الدخول.';
    }
    if (error.contains('google_auth_error') ||
        error.contains('sign_in_failed')) {
      return 'فشل تسجيل الدخول عبر Google. يرجى المحاولة مرة أخرى.';
    }

    // Firestore
    if (error.contains('permission-denied')) {
      return 'ليس لديك صلاحية للقيام بهذا الإجراء.';
    }
    if (error.contains('not-found')) {
      return 'البيانات المطلوبة غير موجودة.';
    }
    if (error.contains('already-exists')) {
      return 'هذا العنصر موجود بالفعل.';
    }
    if (error.contains('resource-exhausted') ||
        error.contains('quota-exceeded')) {
      return 'تم تجاوز الحد المسموح به. يرجى المحاولة لاحقاً.';
    }
    if (error.contains('unavailable') || error.contains('deadline-exceeded')) {
      return 'الخدمة غير متاحة حالياً. يرجى المحاولة مرة أخرى.';
    }

    // Camera / Gallery / Permissions
    if (error.contains('camera_access_denied')) {
      return 'تم رفض إذن الكاميرا. يرجى تفعيله من إعدادات الهاتف.';
    }
    if (error.contains('photo_access_denied')) {
      return 'تم رفض إذن الوصول للصور. يرجى تفعيله من إعدادات الهاتف.';
    }

    // Hive
    if (error.contains('HiveError') || error.contains('Box not found')) {
      return 'حدث خطأ في قاعدة البيانات المحلية. يرجى إعادة تشغيل التطبيق.';
    }

    return 'حدث خطأ غير متوقع. يرجى المحاولة مرة أخرى.';
  }

  // ─── Private helpers ────────────────────────────────────────────

  static String _fromFirebaseAuth(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'البريد الإلكتروني أو كلمة المرور غير صحيحة.';
      case 'email-already-in-use':
        return 'البريد الإلكتروني مستخدم بالفعل. يرجى تسجيل الدخول أو استخدام بريد آخر.';
      case 'weak-password':
        return 'كلمة المرور ضعيفة. يجب أن تكون 6 أحرف على الأقل.';
      case 'invalid-email':
        return 'صيغة البريد الإلكتروني غير صحيحة.';
      case 'user-disabled':
        return 'هذا الحساب معطّل. يرجى التواصل مع الدعم الفني.';
      case 'too-many-requests':
        return 'تم تجاوز عدد المحاولات المسموح به. يرجى الانتظار قليلاً ثم المحاولة مرة أخرى.';
      case 'network-request-failed':
        return 'لا يوجد اتصال بالإنترنت. يرجى التحقق من اتصالك ثم المحاولة مرة أخرى.';
      case 'account-exists-with-different-credential':
        return 'هذا البريد الإلكتروني مسجل مسبقاً بطريقة تسجيل دخول مختلفة.';
      case 'operation-not-allowed':
        return 'طريقة تسجيل الدخول هذه غير مفعّلة. يرجى التواصل مع الدعم الفني.';
      case 'popup-closed-by-user':
      case 'sign_in_aborted':
        return 'تم إلغاء تسجيل الدخول.';
      case 'requires-recent-login':
        return 'يرجى تسجيل الخروج ثم تسجيل الدخول مرة أخرى لإتمام هذا الإجراء.';
      default:
        return 'خطأ في المصادقة (${e.code}). يرجى المحاولة مرة أخرى.';
    }
  }

  static String _fromFirebase(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'ليس لديك صلاحية للقيام بهذا الإجراء.';
      case 'not-found':
        return 'البيانات المطلوبة غير موجودة.';
      case 'already-exists':
        return 'هذا العنصر موجود بالفعل.';
      case 'resource-exhausted':
      case 'quota-exceeded':
        return 'تم تجاوز الحد المسموح به. يرجى المحاولة لاحقاً.';
      case 'unavailable':
      case 'deadline-exceeded':
        return 'الخدمة غير متاحة حالياً. يرجى المحاولة مرة أخرى.';
      case 'cancelled':
        return 'تم إلغاء العملية.';
      case 'data-loss':
        return 'حدث خطأ في البيانات. يرجى الاتصال بالدعم الفني.';
      default:
        return 'خطأ في الاتصال بالخادم. يرجى المحاولة مرة أخرى.';
    }
  }

  static String _fromPlatform(PlatformException e) {
    switch (e.code) {
      case 'camera_access_denied':
        return 'تم رفض إذن الكاميرا. يرجى الانتقال إلى إعدادات الهاتف > DoseMate وتفعيل إذن الكاميرا.';
      case 'photo_access_denied':
        return 'تم رفض إذن الوصول للصور. يرجى الانتقال إلى إعدادات الهاتف > DoseMate وتفعيل إذن الصور.';
      case 'microphone_access_denied':
        return 'تم رفض إذن الميكروفون. يرجى تفعيله من إعدادات الهاتف.';
      case 'storage_access_denied':
        return 'تم رفض إذن الوصول للتخزين. يرجى تفعيله من إعدادات الهاتف.';
      case 'ACTIVITY_NOT_FOUND':
        return 'لا يمكن إجراء هذا الإجراء على هذا الجهاز.';
      default:
        return e.message != null
            ? 'حدث خطأ: ${e.message}'
            : 'حدث خطأ غير متوقع. يرجى المحاولة مرة أخرى.';
    }
  }
}
