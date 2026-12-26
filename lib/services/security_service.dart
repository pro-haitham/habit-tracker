import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:cryptography/cryptography.dart';

class SecurityService {
  static Future<String> hashPin(String pin, {Uint8List? salt}) async {
    final saltBytes = salt ?? _generateRandomBytes(16);
    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: 100000,
      bits: 256,
    );
    final key = await pbkdf2.deriveKeyFromPassword(
      password: pin,
      nonce: saltBytes,
    );
    final keyBytes = await key.extractBytes();
    return jsonEncode({
      'salt': base64Encode(saltBytes),
      'hash': base64Encode(keyBytes),
    });
  }

  static Future<bool> verifyPin(String pin, String storedHashJson) async {
    try {
      final map = jsonDecode(storedHashJson);
      final salt = base64Decode(map['salt'] as String);
      final expectedHash = map['hash'] as String;

      final pbkdf2 = Pbkdf2(
        macAlgorithm: Hmac.sha256(),
        iterations: 100000,
        bits: 256,
      );
      final key = await pbkdf2.deriveKeyFromPassword(
        password: pin,
        nonce: salt,
      );
      final derivedBytes = await key.extractBytes();
      return base64Encode(derivedBytes) == expectedHash;
    } catch (_) {
      return false;
    }
  }

  static Future<String> encryptBackupAes256Gcm(String plainJson, String passphrase) async {
    final salt = _generateRandomBytes(16);
    final nonce = _generateRandomBytes(12);

    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: 100000,
      bits: 256,
    );
    final secretKey = await pbkdf2.deriveKeyFromPassword(
      password: passphrase,
      nonce: salt,
    );

    final algorithm = AesGcm.with256bits();
    final secretBox = await algorithm.encrypt(
      utf8.encode(plainJson),
      secretKey: secretKey,
      nonce: nonce,
    );

    return jsonEncode({
      'schema_version': 2,
      'encrypted': true,
      'kdf': 'PBKDF2-HMAC-SHA256',
      'iterations': 100000,
      'salt': base64Encode(salt),
      'nonce': base64Encode(nonce),
      'ciphertext': base64Encode(secretBox.cipherText),
      'mac': base64Encode(secretBox.mac.bytes),
    });
  }

  static Future<String> decryptBackupAes256Gcm(String encryptedEnvelopeJson, String passphrase) async {
    final Map<String, dynamic> map = jsonDecode(encryptedEnvelopeJson);

    final salt = base64Decode(map['salt'] as String);
    final nonce = base64Decode(map['nonce'] as String);
    final ciphertext = base64Decode(map['ciphertext'] as String);
    final macBytes = base64Decode(map['mac'] as String);
    final iterations = (map['iterations'] as int?) ?? 100000;

    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: 256,
    );
    final secretKey = await pbkdf2.deriveKeyFromPassword(
      password: passphrase,
      nonce: salt,
    );

    final algorithm = AesGcm.with256bits();
    final secretBox = SecretBox(
      ciphertext,
      nonce: nonce,
      mac: Mac(macBytes),
    );

    final clearBytes = await algorithm.decrypt(
      secretBox,
      secretKey: secretKey,
    );

    return utf8.decode(clearBytes);
  }

  static Uint8List _generateRandomBytes(int length) {
    final rng = Random.secure();
    return Uint8List.fromList(List<int>.generate(length, (_) => rng.nextInt(256)));
  }
}
