import 'dart:convert';

import 'package:google_sign_in/google_sign_in.dart';

import 'api_client.dart';
import 'api_config.dart';
import 'token_store.dart';

/// Google 로그인 → 서버 액세스 토큰(JWT).
class AuthService {
  AuthService(this._api, this._store);

  final ApiClient _api;
  final TokenStore _store;

  Future<void>? _ready;

  Future<void> _init() => _ready ??= GoogleSignIn.instance.initialize(
    serverClientId: ApiConfig.googleServerClientId.isEmpty
        ? null
        : ApiConfig.googleServerClientId,
  );

  /// 저장해 둔 토큰을 꺼내 클라이언트에 걸어 줍니다. 로그인돼 있으면 true.
  Future<bool> restore() async {
    final saved = await _store.read();
    if (saved != null && !isExpiring(saved)) {
      _api.token = saved;
      return true;
    }
    // 만료됐거나 곧 만료되는 토큰은 보내지 않습니다. 리프레시 토큰으로 조용히 다시 받습니다.
    _api.token = null;
    try {
      if (await refresh()) return true;
    } on ApiException {
      // 연결이 안 될 때는 로그인을 풀지 않고, 첫 요청이 401을 받으면 다시 시도합니다.
      _api.token = saved;
      return saved != null;
    }
    await _store.clear();
    return false;
  }

  /// JWT의 exp가 지났거나 [margin] 안으로 다가왔는지. 읽을 수 없으면 만료로 봅니다.
  static bool isExpiring(
    String jwt, {
    Duration margin = const Duration(seconds: 60),
    DateTime? now,
  }) {
    try {
      final parts = jwt.split('.');
      if (parts.length != 3) return true;
      final payload = utf8.decode(
        base64Url.decode(base64Url.normalize(parts[1])),
      );
      final exp = (jsonDecode(payload) as Map)['exp'];
      if (exp is! num) return true;
      final expiry = DateTime.fromMillisecondsSinceEpoch(
        exp.toInt() * 1000,
        isUtc: true,
      );
      return !expiry.isAfter((now ?? DateTime.now()).toUtc().add(margin));
    } catch (_) {
      return true;
    }
  }

  Future<void> _exchange(GoogleSignInAccount account) async {
    final idToken = account.authentication.idToken;
    if (idToken == null) {
      throw const ApiException(0, 'Google 인증 정보를 받지 못했어요');
    }
    final json = await _api.post(
      '/auth/google',
      body: {'idToken': idToken},
      auth: false,
    ) as Map<String, dynamic>;
    await _save(json);
  }

  Future<void> _save(Map<String, dynamic> json) async {
    final token = json['accessToken'] as String;
    _api.token = token;
    await _store.write(token);
    final refresh = json['refreshToken'];
    if (refresh is String) await _store.writeRefresh(refresh);
  }

  /// 로그인 창을 띄웁니다. 사용자가 닫으면 false, 실패하면 예외를 던집니다.
  Future<bool> signIn() async {
    await _init();
    final GoogleSignInAccount account;
    try {
      account = await GoogleSignIn.instance.authenticate();
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return false;
      rethrow;
    }
    await _exchange(account);
    return true;
  }

  /// 저장해 둔 리프레시 토큰으로 새 액세스·리프레시 토큰을 받습니다.
  /// 서버가 거절(만료·탈퇴)하면 false, 연결이 안 되면 [ApiException](status 0)을 던집니다.
  Future<bool> refresh() async {
    final refreshToken = await _store.readRefresh();
    if (refreshToken == null) return false;
    try {
      final json = await _api.post(
        '/auth/refresh',
        body: {'refreshToken': refreshToken},
        auth: false,
      ) as Map<String, dynamic>;
      await _save(json);
      return true;
    } on ApiException catch (e) {
      if (e.isNetwork) rethrow;
      return false;
    }
  }

  Future<void> signOut() async {
    _api.token = null;
    await _store.clear();
    try {
      await _init();
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
  }
}
