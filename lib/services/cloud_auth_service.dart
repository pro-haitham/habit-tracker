import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CloudAuthService {
  static final CloudAuthService instance = CloudAuthService._init();
  FirebaseAuth? _auth;

  CloudAuthService._init() {
    if (Firebase.apps.isNotEmpty) {
      try {
        _auth = FirebaseAuth.instance;
      } catch (e) {
        debugPrint('FirebaseAuth instance init notice: $e');
      }
    }
  }

  bool get isConfigured => Firebase.apps.isNotEmpty && _auth != null;

  User? get currentUser => isConfigured ? _auth?.currentUser : null;

  Stream<User?> get authStateChanges {
    if (!isConfigured) return Stream.value(null);
    return _auth!.authStateChanges();
  }

  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (!isConfigured) throw Exception('Firebase is not configured');
    try {
      return await _auth!.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw Exception(_mapAuthError(e));
    }
  }

  Future<UserCredential> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    if (!isConfigured) throw Exception('Firebase is not configured');
    try {
      return await _auth!.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw Exception(_mapAuthError(e));
    }
  }

  Future<void> sendPasswordReset({required String email}) async {
    if (!isConfigured) throw Exception('Firebase is not configured');
    try {
      await _auth!.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw Exception(_mapAuthError(e));
    }
  }

  Future<void> signOut() async {
    if (isConfigured) {
      await _auth!.signOut();
    }
  }

  String _mapAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'The email address is invalid.';
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect password or email.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'weak-password':
        return 'Password should be at least 6 characters.';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';
      default:
        return e.message ?? 'Authentication failed. Please try again.';
    }
  }
}
