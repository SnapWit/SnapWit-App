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
    if (saved == null) return false;
    if (!isExpiring(saved)) {
      _api.token = saved;
      return true;
    }
    // 이미 만료됐거나 곧 만료되는 토큰은 보내지 않습니다. 먼저 조용히 다시 받아 봅니다.
    _api.token = null;
    if (await refresh()) return true;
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
    final token = json['accessToken'] as String;
    _api.token = token;
    await _store.write(token);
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

  /// 창 없이 토큰을 다시 받습니다. 액세스 토큰이 만료됐을 때 씁니다.
  Future<bool> refresh() async {
    try {
      await _init();
      final account = await GoogleSignIn.instance
          .attemptLightweightAuthentication();
      if (account == null) return false;
      await _exchange(account);
      return true;
    } catch (_) {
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
