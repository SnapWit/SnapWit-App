import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'api_config.dart';

/// 서버가 오류로 답했거나 연결하지 못했을 때. [status]가 0이면 연결 문제입니다.
class ApiException implements Exception {
  const ApiException(this.status, this.message);

  final int status;
  final String message;

  bool get isNetwork => status == 0;

  @override
  String toString() => 'ApiException($status): $message';
}

/// 서버 `/api/v1`을 부르는 얇은 클라이언트. JSON과 Bearer 토큰을 다룹니다.
class ApiClient {
  ApiClient({http.Client? client, String? baseUrl})
    : _http = client ?? http.Client(),
      _base = Uri.parse(baseUrl ?? ApiConfig.baseUrl);

  static const _timeout = Duration(seconds: 15);

  final http.Client _http;
  final Uri _base;

  String? token;

  static var _baseLogged = false;

  /// 디버그 빌드에서만 콘솔에 한 줄씩 남깁니다. 토큰, 헤더, 응답 본문, 쿼리는 쓰지 않습니다.
  void _log(String line) {
    if (kDebugMode) debugPrint('[API] $line');
  }

  /// 401을 받으면 토큰을 새로 받아 오는 일. 성공하면 true를 돌려주고 한 번만 다시 시도합니다.
  Future<bool> Function()? onUnauthorized;

  /// 토큰을 새로 받지 못해 로그인이 풀렸을 때(저장된 토큰을 지우고 세션을 로그아웃으로).
  void Function()? onSessionExpired;

  /// 동시에 여러 요청이 401을 받아도 토큰 갱신은 한 번만 합니다.
  Future<bool>? _refreshing;

  Future<bool> _refresh() => _refreshing ??= () async {
    try {
      return await (onUnauthorized?.call() ?? Future.value(false));
    } on ApiException catch (e) {
      // 연결 문제로 갱신을 못 했을 땐 로그인을 풀지 않고 이 요청만 실패시킵니다.
      if (e.isNetwork) rethrow;
      return false;
    } catch (_) {
      return false;
    } finally {
      _refreshing = null;
    }
  }();

  Uri _uri(String path, Map<String, Object?>? query) {
    final params = <String, String>{};
    query?.forEach((key, value) {
      if (value == null) return;
      if (value is Iterable) {
        if (value.isNotEmpty) params[key] = value.join(',');
      } else {
        params[key] = '$value';
      }
    });
    return _base.replace(
      path: '/api/v1$path',
      queryParameters: params.isEmpty ? null : params,
    );
  }

  /// 응답 본문(JSON)을 돌려줍니다. 본문이 없으면(204) null입니다.
  Future<dynamic> send(
    String method,
    String path, {
    Map<String, Object?>? query,
    Object? body,
    bool auth = true,
    bool retry = true,
  }) async {
    final request = http.Request(method, _uri(path, query));
    request.headers['Accept'] = 'application/json';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }
    final bearer = token;
    if (auth && bearer != null) {
      request.headers['Authorization'] = 'Bearer $bearer';
    }

    if (kDebugMode && !_baseLogged) {
      _baseLogged = true;
      _log('base URL = $_base');
    }
    final watch = Stopwatch()..start();
    final http.Response response;
    try {
      response = await http.Response.fromStream(
        await _http.send(request).timeout(_timeout),
      );
    } on TimeoutException {
      _log(
        '$method $path FAILED: TimeoutException (${watch.elapsedMilliseconds}ms)',
      );
      throw const ApiException(0, '서버 응답이 늦어요. 잠시 뒤에 다시 해 주세요');
    } catch (e) {
      _log('$method $path FAILED: ${e.runtimeType} $e');
      throw const ApiException(0, '서버에 연결하지 못했어요');
    }
    _log(
      '$method $path -> ${response.statusCode} (${watch.elapsedMilliseconds}ms)',
    );

    if (response.statusCode == 401 && auth && bearer != null && retry) {
      if (token == bearer) {
        _log('$method $path 401, 토큰을 새로 받는 중');
        if (await _refresh()) {
          _log('토큰 새로 받음, $method $path 다시 시도');
          return send(method, path, query: query, body: body, retry: false);
        }
        // 새로 받지 못함: 낡은 토큰을 버리고 손님으로 돌아갑니다.
        if (token == bearer) {
          token = null;
          _log('토큰 갱신 실패, 손님으로 전환');
          onSessionExpired?.call();
        }
      }
      // 이미 다른 요청이 토큰을 바꿨거나 지웠으면 그 상태로 한 번만 다시 시도합니다.
      return send(
        method,
        path,
        query: query,
        body: body,
        auth: token != null,
        retry: false,
      );
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.bodyBytes.isEmpty) return null;
      return jsonDecode(utf8.decode(response.bodyBytes));
    }
    final error = ApiException(response.statusCode, _messageOf(response));
    _log('$method $path FAILED: $error');
    throw error;
  }

  static String _messageOf(http.Response response) {
    try {
      final json = jsonDecode(utf8.decode(response.bodyBytes));
      if (json is Map && json['message'] is String) {
        return json['message'] as String;
      }
    } catch (_) {}
    return '요청을 처리하지 못했어요 (${response.statusCode})';
  }

  Future<dynamic> get(String path, {Map<String, Object?>? query}) =>
      send('GET', path, query: query);
  Future<dynamic> post(String path, {Object? body, bool auth = true}) =>
      send('POST', path, body: body, auth: auth);
  Future<dynamic> put(String path, {Object? body}) =>
      send('PUT', path, body: body);
  Future<dynamic> delete(String path) => send('DELETE', path);
}
