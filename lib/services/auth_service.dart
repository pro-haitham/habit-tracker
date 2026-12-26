import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';

class AuthService {
  static final AuthService instance = AuthService._init();
  final LocalAuthentication _auth = LocalAuthentication();

  AuthService._init();

  Future<bool> authenticateBiometrics({String reason = 'Unlock Habit Tracker'}) async {
    if (kIsWeb) return false;

    try {
      final canAuth = await _auth.canCheckBiometrics || await _auth.isDeviceSupported();
      if (!canAuth) return false;

      return await _auth.authenticate(
        localizedReason: reason,
      );
    } catch (e) {
      debugPrint('Biometric auth error: $e');
      return false;
    }
  }
}
