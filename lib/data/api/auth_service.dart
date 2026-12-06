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
    _api.token = saved;
    return saved != null;
  }

  Future<void> _exchange(GoogleSignInAccount account) async {
    final idToken = account.authentication.idToken;
    if (idToken == null) {
      throw const ApiException(0, 'Google 인증 정보를 받지 못했어요');
    }
    final json =
        await _api.post('/auth/google', body: {'idToken': idToken}, auth: false)
            as Map<String, dynamic>;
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
