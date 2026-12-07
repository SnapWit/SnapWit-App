/// 서버 주소와 Google 로그인 설정. 실행할 때 `--dart-define`으로 바꿀 수 있습니다.
///
/// 예) flutter run --dart-define=API_BASE_URL=https://api.example.com
///                 --dart-define=GOOGLE_SERVER_CLIENT_ID=xxxx.apps.googleusercontent.com
///
/// `GOOGLE_SERVER_CLIENT_ID`는 기본값이 있어, 다른 클라이언트를 쓸 때만 넣으면 됩니다.
///
/// 기본값 `10.0.2.2`는 안드로이드 에뮬레이터에서 본 PC(localhost)입니다.
/// 실제 폰에서 PC 서버를 쓰려면 PC의 IP 주소를 넣으세요.
/// 호스팅이 정해지면 기본값을 그 주소로 바꿉니다.
class ApiConfig {
  const ApiConfig._();

  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8080',
  );

  /// 서버의 `GOOGLE_CLIENT_ID`와 같은 Web 클라이언트 ID.
  /// 공개되는 OAuth 클라이언트 ID라서 비밀값이 아닙니다.
  static const googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue:
        '877739927283-mfom16ahrji7p7srl5kes4aricnsse2n.apps.googleusercontent.com',
  );
}
