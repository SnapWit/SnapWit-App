import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:snapwit/data/api/api_client.dart';
import 'package:snapwit/data/api/auth_service.dart';
import 'package:snapwit/data/api/token_store.dart';

String jwt(DateTime expiry) {
  String part(Object o) =>
      base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
  return '${part({'alg': 'HS256'})}.'
      '${part({'exp': expiry.millisecondsSinceEpoch ~/ 1000})}.sig';
}

class MemoryStore extends TokenStore {
  MemoryStore(this.value);

  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String token) async => value = token;

  @override
  Future<void> clear() async => value = null;
}

/// 토큰이 실린 요청은 401, 아니면 200을 돌려주는 서버.
http.Client strictServer(List<String> log) => MockClient((request) async {
  log.add(
    '${request.method} ${request.url.path} '
    '${request.headers.containsKey('Authorization') ? 'auth' : 'guest'}',
  );
  if (request.headers.containsKey('Authorization')) {
    return http.Response('{"message":"expired"}', 401);
  }
  if (request.url.path.endsWith('/me/likes')) {
    return http.Response('{"message":"login"}', 401);
  }
  return http.Response('[]', 200);
});

void main() {
  test('만료된 토큰이 401을 받으면 버리고 손님으로 다시 시도한다', () async {
    final log = <String>[];
    final client = ApiClient(client: strictServer(log), baseUrl: 'http://x')
      ..token = 'old';
    var expired = 0;
    client.onUnauthorized = () async => false;
    client.onSessionExpired = () => expired++;

    final body = await client.get('/categories');

    expect(body, isEmpty);
    expect(client.token, isNull);
    expect(expired, 1);
    expect(log, [
      'GET /api/v1/categories auth',
      'GET /api/v1/categories guest',
    ]);
  });

  test('로그인이 필요한 곳은 손님으로 다시 시도해도 401로 끝난다', () async {
    final client = ApiClient(client: strictServer([]), baseUrl: 'http://x')
      ..token = 'old';
    client.onUnauthorized = () async => false;

    expect(
      client.get('/me/likes'),
      throwsA(isA<ApiException>().having((e) => e.status, 'status', 401)),
    );
  });

  test('콜백이 없어도 멈추지 않고 손님으로 바뀐다', () async {
    final client = ApiClient(client: strictServer([]), baseUrl: 'http://x')
      ..token = 'old';
    expect(await client.get('/cards'), isEmpty);
    expect(client.token, isNull);
  });

  test('동시에 401을 받아도 토큰 갱신은 한 번만 한다', () async {
    final client = ApiClient(client: strictServer([]), baseUrl: 'http://x')
      ..token = 'old';
    var refreshes = 0;
    var expired = 0;
    client.onUnauthorized = () async {
      refreshes++;
      await Future<void>.delayed(const Duration(milliseconds: 20));
      return false;
    };
    client.onSessionExpired = () => expired++;

    await Future.wait([
      client.get('/categories'),
      client.get('/cards'),
      client.get('/cards/trending'),
    ]);

    expect(refreshes, 1);
    expect(expired, 1);
  });

  test('토큰을 새로 받으면 새 토큰으로 한 번 다시 시도한다', () async {
    final seen = <String?>[];
    final client = ApiClient(
      client: MockClient((request) async {
        seen.add(request.headers['Authorization']);
        return request.headers['Authorization'] == 'Bearer new'
            ? http.Response('[]', 200)
            : http.Response('', 401);
      }),
      baseUrl: 'http://x',
    )..token = 'old';
    client.onUnauthorized = () async {
      client.token = 'new';
      return true;
    };

    await client.get('/cards');

    expect(seen, ['Bearer old', 'Bearer new']);
  });

  group('저장된 토큰 복원', () {
    test('만료 여부를 exp로 판단한다', () {
      final now = DateTime.utc(2026, 12, 10, 12);
      bool expiring(Duration d) =>
          AuthService.isExpiring(jwt(now.add(d)), now: now);
      expect(expiring(const Duration(minutes: -1)), isTrue);
      expect(expiring(const Duration(seconds: 30)), isTrue);
      expect(expiring(const Duration(minutes: 30)), isFalse);
      expect(AuthService.isExpiring('깨진 토큰'), isTrue);
    });

    test('만료된 토큰은 보내지 않고 지운 뒤 손님으로 시작한다', () async {
      final store = MemoryStore(
        jwt(DateTime.now().subtract(const Duration(hours: 2))),
      );
      final api = ApiClient(client: strictServer([]), baseUrl: 'http://x');
      final ok = await AuthService(api, store).restore();
      expect(ok, isFalse);
      expect(api.token, isNull);
      expect(store.value, isNull);
    });

    test('아직 유효한 토큰은 그대로 쓴다', () async {
      final fresh = jwt(DateTime.now().add(const Duration(minutes: 30)));
      final store = MemoryStore(fresh);
      final api = ApiClient(client: strictServer([]), baseUrl: 'http://x');
      expect(await AuthService(api, store).restore(), isTrue);
      expect(api.token, fresh);
    });
  });
}
