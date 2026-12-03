import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Thin wrapper so the rest of the app never touches flutter_secure_storage
/// directly — only this file knows the storage keys.
class SecureStorage {
  static const _storage = FlutterSecureStorage();
  static const _tokenKey = 'hrms_access_token';
  static const _expiryKey = 'hrms_token_expiry';

  static Future<void> saveToken(String token, DateTime expiresAt) async {
    await _storage.write(key: _tokenKey, value: token);
    await _storage.write(key: _expiryKey, value: expiresAt.toIso8601String());
  }

  static Future<String?> readToken() => _storage.read(key: _tokenKey);

  static Future<DateTime?> readExpiry() async {
    final raw = await _storage.read(key: _expiryKey);
    if (raw == null) return null;
    return DateTime.tryParse(raw);
  }

  static Future<void> clear() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _expiryKey);
  }
}
