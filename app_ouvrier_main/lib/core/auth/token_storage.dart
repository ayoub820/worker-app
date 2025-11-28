import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStorage {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  static const String _accessTokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _userIdKey = 'user_id';
  static const String _employeeIdKey = 'employee_id';

  Future<void> saveAccessToken(String token) async =>
      await _storage.write(key: _accessTokenKey, value: token);

  Future<void> saveRefreshToken(String token) async =>
      await _storage.write(key: _refreshTokenKey, value: token);

  Future<String?> getAccessToken() async =>
      await _storage.read(key: _accessTokenKey);

  Future<String?> getRefreshToken() async =>
      await _storage.read(key: _refreshTokenKey);

  Future<void> clearTokens() async {
    await _storage.delete(key: _accessTokenKey);
    await _storage.delete(key: _refreshTokenKey);
  }

  Future<bool> hasToken() async {
    final token = await getAccessToken();
    return token != null && token.isNotEmpty;
  }

  Future<void> saveEmployeeId(String id) async =>
      await _storage.write(key: _employeeIdKey, value: id);

  Future<void> saveUserId(String id) async =>
      await _storage.write(key: _userIdKey, value: id);

  Future<String?> getUserId() async => await _storage.read(key: _userIdKey);

  // ✅ Added to fix NotificationService
  Future<String?> getEmployeeId() async =>
      await _storage.read(key: _employeeIdKey);
}
