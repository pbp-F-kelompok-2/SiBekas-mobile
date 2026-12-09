import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SavedSession {
  const SavedSession(this.token, this.username, this.isStaff);
  final String token;
  final String? username;
  final bool isStaff;
}

/// Menyimpan sesi login di penyimpanan aman perangkat.
class SessionStore {
  const SessionStore();

  static const _storage = FlutterSecureStorage();
  static const _tokenKey = 'auth_token';
  static const _usernameKey = 'auth_username';
  static const _staffKey = 'auth_is_staff';

  Future<SavedSession?> read() async {
    try {
      final token = await _storage.read(key: _tokenKey);
      if (token == null || token.isEmpty) return null;
      final username = await _storage.read(key: _usernameKey);
      final staff = await _storage.read(key: _staffKey);
      return SavedSession(token, username, staff == 'true');
    } catch (_) {
      return null;
    }
  }

  Future<void> save(String token, String? username, bool isStaff) async {
    try {
      await _storage.write(key: _tokenKey, value: token);
      await _storage.write(key: _usernameKey, value: username ?? '');
      await _storage.write(key: _staffKey, value: '$isStaff');
    } catch (_) {}
  }

  Future<void> clear() async {
    try {
      await _storage.delete(key: _tokenKey);
      await _storage.delete(key: _usernameKey);
      await _storage.delete(key: _staffKey);
    } catch (_) {}
  }
}
