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
  MemoryStore(this.value, {this.refresh});

  String? value;
  String? refresh;

  @override
  Future<String?> readRefresh() async => refresh;

  @override
  Future<void> writeRefresh(String token) async => refresh = token;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String token) async => value = token;

  @override
  Future<void> clear() async {
    value = null;
    refresh = null;
  }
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

  test('401이면 /auth/refresh로 새 토큰을 받아 원래 요청을 다시 보낸다', () async {
    final log = <String>[];
    final client = ApiClient(
      client: MockClient((request) async {
        log.add(
          '${request.url.path} ${request.headers['Authorization'] ?? '-'}',
        );
        if (request.url.path.endsWith('/auth/refresh')) {
          return http.Response(
            jsonEncode({'accessToken': 'a2', 'refreshToken': 'r2'}),
            200,
          );
        }
        return request.headers['Authorization'] == 'Bearer a2'
            ? http.Response('[]', 200)
            : http.Response('', 401);
      }),
      baseUrl: 'http://x',
    )..token = 'a1';
    final store = MemoryStore('a1', refresh: 'r1');
    final auth = AuthService(client, store);
    client.onUnauthorized = auth.refresh;

    await client.get('/cards');

    expect(log, [
      '/api/v1/cards Bearer a1',
      '/api/v1/auth/refresh -',
      '/api/v1/cards Bearer a2',
    ]);
    expect(store.refresh, 'r2');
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

    test('리프레시 토큰이 없으면 만료된 토큰을 지우고 손님으로 시작한다', () async {
      final store = MemoryStore(
        jwt(DateTime.now().subtract(const Duration(hours: 2))),
      );
      final api = ApiClient(client: strictServer([]), baseUrl: 'http://x');
      expect(await AuthService(api, store).restore(), isFalse);
      expect(api.token, isNull);
      expect(store.value, isNull);
    });

    test('만료된 토큰은 리프레시 토큰으로 조용히 새로 받고 둘 다 저장한다', () async {
      final fresh = jwt(DateTime.now().add(const Duration(minutes: 60)));
      final bodies = <String>[];
      final api = ApiClient(
        client: MockClient((request) async {
          expect(request.url.path, '/api/v1/auth/refresh');
          expect(request.headers.containsKey('Authorization'), isFalse);
          bodies.add(request.body);
          return http.Response(
            jsonEncode({
              'accessToken': fresh,
              'refreshToken': 'r2',
              'tokenType': 'Bearer',
            }),
            200,
          );
        }),
        baseUrl: 'http://x',
      );
      final store = MemoryStore(
        jwt(DateTime.now().subtract(const Duration(hours: 2))),
        refresh: 'r1',
      );

      expect(await AuthService(api, store).restore(), isTrue);
      expect(jsonDecode(bodies.single), {'refreshToken': 'r1'});
      expect(api.token, fresh);
      expect(store.value, fresh);
      expect(store.refresh, 'r2');
    });

    test('서버가 리프레시 토큰을 거절하면 둘 다 지우고 손님으로 시작한다', () async {
      final api = ApiClient(
        client: MockClient((_) async => http.Response('{"message":"x"}', 401)),
        baseUrl: 'http://x',
      );
      final store = MemoryStore(
        jwt(DateTime.now().subtract(const Duration(hours: 2))),
        refresh: 'old',
      );
      expect(await AuthService(api, store).restore(), isFalse);
      expect(store.value, isNull);
      expect(store.refresh, isNull);
    });

    test('연결이 안 될 때는 로그인을 풀지 않는다', () async {
      final api = ApiClient(
        client: MockClient((_) async => throw http.ClientException('offline')),
        baseUrl: 'http://x',
      );
      final old = jwt(DateTime.now().subtract(const Duration(hours: 2)));
      final store = MemoryStore(old, refresh: 'r1');
      expect(await AuthService(api, store).restore(), isTrue);
      expect(store.refresh, 'r1');
      expect(store.value, old);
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
