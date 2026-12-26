import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:habittracker/services/security_service.dart';

void main() {
  group('SecurityService Tests', () {
    test('PBKDF2 PIN hashing and verification', () async {
      const pin = '1234';
      final hashJson = await SecurityService.hashPin(pin);

      expect(hashJson.contains('salt'), isTrue);
      expect(hashJson.contains('hash'), isTrue);

      final isCorrect = await SecurityService.verifyPin('1234', hashJson);
      expect(isCorrect, isTrue);

      final isWrong = await SecurityService.verifyPin('9999', hashJson);
      expect(isWrong, isFalse);
    });

    test('AES-256-GCM + PBKDF2 Backup Encryption & Decryption', () async {
      const plainJson = '{"schema_version":2,"habits":[{"id":1,"habit_name":"Exercise"}]}';
      const passphrase = 'MySecretPassphrase123!';

      final encryptedJson = await SecurityService.encryptBackupAes256Gcm(plainJson, passphrase);

      expect(encryptedJson.contains('"encrypted":true'), isTrue);
      expect(encryptedJson.contains('"kdf":"PBKDF2-HMAC-SHA256"'), isTrue);

      final decrypted = await SecurityService.decryptBackupAes256Gcm(encryptedJson, passphrase);
      expect(decrypted, plainJson);
    });

    test('AES-256-GCM Decryption throws on wrong passphrase', () async {
      const plainJson = '{"data":"test"}';
      const passphrase = 'correct_passphrase';

      final encryptedJson = await SecurityService.encryptBackupAes256Gcm(plainJson, passphrase);

      expect(
        SecurityService.decryptBackupAes256Gcm(encryptedJson, 'wrong_passphrase'),
        throwsA(anything),
      );
    });

    test('AES-256-GCM Decryption throws on tampered ciphertext', () async {
      const plainJson = '{"data":"test"}';
      const passphrase = 'correct_passphrase';

      final encryptedJson = await SecurityService.encryptBackupAes256Gcm(plainJson, passphrase);
      final Map<String, dynamic> map = jsonDecode(encryptedJson);
      final cipherBytes = base64Decode(map['ciphertext'] as String);
      cipherBytes[0] = (cipherBytes[0] + 1) % 256;
      map['ciphertext'] = base64Encode(cipherBytes);
      final tamperedJson = jsonEncode(map);

      expect(
        SecurityService.decryptBackupAes256Gcm(tamperedJson, passphrase),
        throwsA(anything),
      );
    });
  });
}
