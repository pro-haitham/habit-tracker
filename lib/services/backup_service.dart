import 'dart:convert';
import 'package:crypto/crypto.dart';
import '../models/habit.dart';
import '../data/database_helper.dart';

class BackupService {
  static Future<String> generateBackupJson({String? passphrase}) async {
    final habits = await DatabaseHelper.instance.getAllHabitsInDatabase();
    final settings = await DatabaseHelper.instance.getAllSettingsInDatabase();

    final backupData = {
      'schema_version': 2,
      'created_at': DateTime.now().toIso8601String(),
      'habits': habits.map((h) => h.toMap()).toList(),
      'settings': settings,
    };

    final rawJson = jsonEncode(backupData);

    if (passphrase != null && passphrase.isNotEmpty) {
      final encrypted = _encryptString(rawJson, passphrase);
      return jsonEncode({
        'schema_version': 2,
        'encrypted': true,
        'payload': encrypted,
      });
    }

    return rawJson;
  }

  static Future<bool> restoreBackupJson(String jsonContent, {String? passphrase}) async {
    try {
      final Map<String, dynamic> decoded = jsonDecode(jsonContent);

      final version = decoded['schema_version'] as int? ?? 1;
      if (version < 1 || version > 2) {
        throw FormatException('Unsupported backup schema version: $version');
      }

      Map<String, dynamic> dataMap = decoded;

      if (decoded['encrypted'] == true) {
        final payload = decoded['payload'] as String?;
        if (payload == null || passphrase == null || passphrase.isEmpty) {
          throw FormatException('Passphrase required for encrypted backup');
        }

        final decryptedJson = _decryptString(payload, passphrase);
        dataMap = jsonDecode(decryptedJson);
      }

      final habitsList = (dataMap['habits'] as List?) ?? [];
      final settingsMap = (dataMap['settings'] as Map?)?.cast<String, String>() ?? {};

      final habits = habitsList.map((h) => Habit.fromMap(Map<String, dynamic>.from(h))).toList();

      await DatabaseHelper.instance.replaceAllData(
        habits: habits,
        settings: settingsMap,
      );

      return true;
    } catch (e) {
      rethrow;
    }
  }

  static String _encryptString(String plainText, String passphrase) {
    final keyBytes = sha256.convert(utf8.encode(passphrase)).bytes;
    final textBytes = utf8.encode(plainText);
    final resultBytes = List<int>.filled(textBytes.length, 0);

    for (int i = 0; i < textBytes.length; i++) {
      resultBytes[i] = textBytes[i] ^ keyBytes[i % keyBytes.length];
    }

    return base64Encode(resultBytes);
  }

  static String _decryptString(String cipherText, String passphrase) {
    final keyBytes = sha256.convert(utf8.encode(passphrase)).bytes;
    final textBytes = base64Decode(cipherText);
    final resultBytes = List<int>.filled(textBytes.length, 0);

    for (int i = 0; i < textBytes.length; i++) {
      resultBytes[i] = textBytes[i] ^ keyBytes[i % keyBytes.length];
    }

    return utf8.decode(resultBytes);
  }
}
