import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive/hive.dart';
import 'package:dose_mate/core/di/hive_boxes.dart';
import 'package:dose_mate/core/models/user_settings_model.dart';
import 'package:dose_mate/core/services/firestore_sync_service.dart';
import 'package:dose_mate/core/services/incoming_notification_listener.dart';
import 'package:dose_mate/core/utils/error_messages.dart';
import 'package:dose_mate/features/medication/domain/repositories/medication_repository.dart';
import '../../domain/repositories/auth_repository.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final AuthRepository _authRepository;
  final MedicationRepository _medicationRepository;
  final FirestoreSyncService _firestoreSync;
  final IncomingNotificationListener _notificationListener;
  StreamSubscription? _authSubscription;

  AuthCubit(
    this._authRepository,
    this._medicationRepository,
    this._firestoreSync,
    this._notificationListener,
  ) : super(AuthInitial()) {
    _authSubscription = _authRepository.authStateChanges.listen((user) async {
      if (user != null) {
        await _restoreAllFromFirestore(user);
        // Start listening for incoming notifications from caregivers/patients
        await _notificationListener.startListening();
        emit(Authenticated(user));
      } else {
        // Stop listener on logout
        _notificationListener.stopListening();
        emit(Unauthenticated());
      }
    });
  }

  void _syncUserToHive(User user, {UserSettingsModel? restoredSettings}) {
    try {
      final box = Hive.box<UserSettingsModel>(HiveBoxes.userSettings.name);
      final current = restoredSettings ?? box.get('settings') ?? const UserSettingsModel();
      final updated = current.copyWith(
        userName: user.displayName?.isNotEmpty == true ? user.displayName! : current.userName,
        email: user.email ?? current.email,
        hasSeenOnboarding: true,
      );
      box.put('settings', updated);
    } catch (_) {}
  }

  Future<void> _restoreAllFromFirestore(User user) async {
    try {
      final restoredSettings = await _firestoreSync.restoreUserSettings();
      _syncUserToHive(user, restoredSettings: restoredSettings);

      await _medicationRepository.restoreFromFirestore();
    } catch (_) {}
  }

  Future<void> syncSettingsToFirestore(UserSettingsModel settings) async {
    await _firestoreSync.syncUserSettings(settings);
  }

  Future<void> signIn({required String email, required String password}) async {
    emit(AuthLoading());
    try {
      final user = await _authRepository.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      if (user != null) {
        emit(Authenticated(user));
      } else {
        emit(const AuthError('فشل تسجيل الدخول. يرجى المحاولة مرة أخرى.'));
      }
    } catch (e) {
      emit(AuthError(_mapErrorToMessage(e.toString())));
    }
  }

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    emit(AuthLoading());
    try {
      final user = await _authRepository.signUpWithEmailAndPassword(
        name: name,
        email: email,
        password: password,
      );
      if (user != null) {
        emit(Authenticated(user));
      } else {
        emit(const AuthError('فشل إنشاء الحساب. يرجى المحاولة مرة أخرى.'));
      }
    } catch (e) {
      emit(AuthError(_mapErrorToMessage(e.toString())));
    }
  }

  Future<void> signInWithGoogle() async {
    emit(AuthLoading());
    try {
      final user = await _authRepository.signInWithGoogle();
      if (user != null) {
        emit(Authenticated(user));
      } else {
        emit(Unauthenticated());
      }
    } catch (e) {
      emit(AuthError(AppErrorMessages.fromException(e)));
    }
  }

  Future<void> signOut() async {
    emit(AuthLoading());
    try {
      await _authRepository.signOut();
      emit(Unauthenticated());
    } catch (e) {
      emit(AuthError(AppErrorMessages.fromException(e)));
    }
  }

  Future<void> sendPasswordReset({required String email}) async {
    emit(AuthLoading());
    try {
      await _authRepository.resetPassword(email: email);
      emit(PasswordResetSent());
    } catch (e) {
      emit(AuthError(_mapErrorToMessage(e.toString())));
    }
  }

  String _mapErrorToMessage(String error) {
    if (error.contains('user-not-found') || error.contains('invalid-credential')) {
      return 'البريد الإلكتروني أو كلمة المرور غير صحيحة.';
    } else if (error.contains('email-already-in-use')) {
      return 'البريد الإلكتروني مستخدم بالفعل.';
    } else if (error.contains('weak-password')) {
      return 'كلمة المرور ضعيفة للغاية.';
    } else if (error.contains('invalid-email')) {
      return 'البريد الإلكتروني غير صالح.';
    } else if (error.contains('network-request-failed')) {
      return 'حدث خطأ في الشبكة. يرجى التحقق من اتصالك بالإنترنت.';
    } else if (error.contains('account-exists-with-different-credential')) {
      return 'هذا البريد الإلكتروني مسجل مسبقاً بطريقة تسجيل دخول أخرى.';
    } else if (error.contains('operation-not-allowed')) {
      return 'تسجيل الدخول عبر Google غير مفعل. يرجى التواصل مع الدعم الفني.';
    } else if (error.contains('popup-closed-by-user')) {
      return 'تم إلغاء تسجيل الدخول عبر Google.';
    } else if (error.contains('sign_in_aborted') || error.contains('canceled')) {
      return 'تم إلغاء تسجيل الدخول عبر Google.';
    } else if (error.contains('google_auth_error')) {
      return 'خطأ في تسجيل الدخول عبر Google.';
    }
    return 'حدث خطأ ما. يرجى المحاولة مرة أخرى لاحقاً.';
  }

  @override
  Future<void> close() {
    _authSubscription?.cancel();
    return super.close();
  }
}
