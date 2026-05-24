import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';

class AuthViewModel extends ChangeNotifier {
  final AuthService _authService = AuthService();

  User? get currentUser => _authService.currentUser;
  Stream<User?> get authStateChanges => _authService.authStateChanges;

  Future<UserCredential> registerWithEmail({
    required String name,
    required String email,
    required String password,
  }) {
    return _authService.registerWithEmail(
      name: name,
      email: email,
      password: password,
    );
  }

  Future<UserCredential> loginWithEmail({
    required String email,
    required String password,
  }) {
    return _authService.loginWithEmail(
      email: email,
      password: password,
    );
  }

  Future<void> logout() {
    return _authService.logout();
  }
}
