import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// 서버가 준 액세스 토큰을 기기에 안전하게 보관합니다.
class TokenStore {
  const TokenStore([this._storage = const FlutterSecureStorage()]);

  static const _key = 'access_token';
  static const _refreshKey = 'refresh_token';

  final FlutterSecureStorage _storage;

  Future<String?> read() async {
    try {
      return await _storage.read(key: _key);
    } catch (_) {
      return null;
    }
  }

  Future<void> write(String token) async {
    try {
      await _storage.write(key: _key, value: token);
    } catch (_) {
      // 저장하지 못해도 이번 실행에서는 계속 쓸 수 있습니다.
    }
  }

  /// 액세스 토큰이 만료됐을 때 새 토큰을 받는 데 쓰는 긴 수명(30일) 토큰.
  Future<String?> readRefresh() async {
    try {
      return await _storage.read(key: _refreshKey);
    } catch (_) {
      return null;
    }
  }

  Future<void> writeRefresh(String token) async {
    try {
      await _storage.write(key: _refreshKey, value: token);
    } catch (_) {}
  }

  /// 두 토큰을 모두 지웁니다.
  Future<void> clear() async {
    try {
      await _storage.delete(key: _key);
      await _storage.delete(key: _refreshKey);
    } catch (_) {}
  }
}
