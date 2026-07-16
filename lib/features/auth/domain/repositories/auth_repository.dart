import 'package:firebase_auth/firebase_auth.dart';

abstract class AuthRepository {
  Future<User?> signUpWithEmailAndPassword({
    required String name,
    required String email,
    required String password,
  });

  Future<User?> signInWithEmailAndPassword({
    required String email,
    required String password,
  });

  Future<User?> signInWithGoogle();

  Future<void> signOut();

  Future<void> resetPassword({required String email});

  User? get currentUser;

  Stream<User?> get authStateChanges;
}
