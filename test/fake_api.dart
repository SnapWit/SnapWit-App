import 'dart:convert';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import 'package:flutter_riverpod/misc.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:snapwit/data/api/api_client.dart';
import 'package:snapwit/data/api/auth_service.dart';
import 'package:snapwit/data/sample_data.dart';

import 'fake_data.dart';

import 'package:snapwit/shared/card_image.dart';
import 'package:snapwit/state/api_providers.dart';

const _titles = [
  '문어는 심장이 세 개예요',
  '꿀은 몇 천 년이 지나도 상하지 않아요',
  '에펠탑은 여름에 조금 더 높아져요',
  '번개는 같은 곳에 여러 번 칠 수 있어요',
  '고양이는 단맛을 느끼지 못해요',
  '바나나는 사실 베리예요',
  '달은 매년 조금씩 멀어져요',
  '상어는 뼈가 없어요',
];

Map<String, dynamic> fakeCard(int i) => {
  'id': 'card-$i',
  'categoryId': 1 + i % 3,
  'title': _titles[i],
  'summary': ['첫째 줄 $i', '둘째 줄 $i', '셋째 줄 $i'],
  'shortBody': '짧은 본문 $i',
  'point': '포인트 $i',
  'viewCount': 100 * i,
  'likeCount': 10 * i,
  'createdAt': DateTime.now().toUtc().toIso8601String(),
  // 1번 카드만 그림이 있습니다.
  'imageUrl': i == 1 ? 'https://example.test/1.jpg' : null,
  'imageCredit': i == 1
      ? {
          'author': '홍길동',
          'license': 'CC BY 4.0',
          'sourceUrl': 'https://example.test/photo',
        }
      : null,
};

List<Map<String, dynamic>> get fakeCards => [
  for (var i = 0; i < _titles.length; i++) fakeCard(i),
];

/// 마크다운 본문. `markdown: true`이면 모든 카드가 이 본문을 씁니다.
const fakeMarkdown =
    '첫 문단은 **심장** 이야기예요\n\n## 왜 세 개일까\n\n보통 문단\n\n> 첫째 알림\n> 둘째 **알림**';

/// 본문 그림이 있는 본문. 2번은 이미지 목록에 없어서 줄이 사라져야 합니다.
const fakeInlineBody = '첫 문단\n\n[[img:1|본문 그림 설명]]\n\n둘째 문단\n\n[[img:2|없는 그림]]';

/// 가짜 서버의 퀴즈: 앱의 연습 문제와 같은 15문제. 번호는 `q-0`부터입니다.
final _fakeQuizzes = [...dailyQuestions, ...bonusQuestions];

/// 서버 대신 고정된 답을 돌려주는 가짜 HTTP 클라이언트.
http.Client fakeHttp({
  bool empty = false,
  List<String>? log,
  bool markdown = false,
  bool inlineImages = false,
  int failReports = 0,
}) {
  var reportFailures = failReports;
  // 가짜 서버가 기억하는 오늘의 퀴즈 상태.
  final solvedQuizzes = <int>[];
  final attempts = <Map<String, dynamic>>[];
  var rewarded = false;
  return MockClient((request) async {
    log?.add(request.url.path);
    http.Response json(Object body) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
    final path = request.url.path.replaceFirst('/api/v1', '');
    if (request.method == 'POST' &&
        (path.endsWith('/image-report') || path.endsWith('/report')) &&
        reportFailures > 0) {
      reportFailures--;
      return http.Response('', 500);
    }
    Map<String, dynamic> quizToday() {
      final limit = 5 + (rewarded ? 10 : 0);
      final remaining = limit - solvedQuizzes.length;
      return {
        'limit': limit,
        'solved': solvedQuizzes.length,
        'rewardClaimed': rewarded,
        'quizzes': [
          for (var i = 0; i < _fakeQuizzes.length && remaining > 0; i++)
            if (!solvedQuizzes.contains(i) && i < limit)
              {
                'id': 'q-$i',
                'cardId': null,
                'type': _fakeQuizzes[i].isOx ? 'ox' : 'short',
                'question': _fakeQuizzes[i].text,
                'shortTitle': _fakeQuizzes[i].title,
                'hint': null,
              },
        ].take(remaining).toList(),
      };
    }

    if (request.method == 'POST' && path.startsWith('/quiz/q-')) {
      final i = int.parse(path.substring('/quiz/q-'.length).split('/').first);
      final answer = (jsonDecode(request.body) as Map)['answer'] as String;
      final q = _fakeQuizzes[i];
      final correct = q.accepts(answer);
      solvedQuizzes.add(i);
      attempts.insert(0, {
        'id': 'a-$i',
        'quizId': 'q-$i',
        'shortTitle': q.title,
        'question': q.text,
        'myAnswer': answer,
        'correct': correct,
        'cardId': null,
        'correctAnswer': q.answer,
        'explanation': q.explanation,
        'solvedAt': DateTime.now().toUtc().toIso8601String(),
      });
      return json({
        'correct': correct,
        'correctAnswer': q.answer,
        'explanation': q.explanation,
        'cardId': null,
        'solved': solvedQuizzes.length,
        'limit': 5 + (rewarded ? 10 : 0),
      });
    }
    if (request.method == 'POST' && path == '/quiz/reward') {
      rewarded = true;
      return json(quizToday());
    }
    if (request.method == 'GET') {
      if (path == '/quiz/today') return json(quizToday());
      if (path == '/me') {
        return json({
          'id': 'me',
          'displayName': '테스트',
          'email': 'test@example.test',
          'historyPaused': false,
        });
      }
      if (path == '/me/attempts') return json(attempts);
      if (path == '/me/history') {
        return json({'items': <Object>[], 'nextCursor': null});
      }
      // 앱의 기본값(동물, 역사)과 같은 관심 분야.
      if (path == '/me/interests') return json([2, 3]);
      if (path == '/sources') {
        return json([
          for (var i = 0; i < portalSites.length; i++)
            {
              'id': i + 1,
              'name': portalSites[i].name,
              'domain': portalSites[i].domain,
              'tier': 'A',
            },
        ]);
      }
      if (path == '/me/source-prefs') {
        return json([
          {
            'sourceId': 1,
            'name': '위키백과',
            'domain': 'wikipedia.org',
            'level': 'required',
          },
          {
            'sourceId': 2,
            'name': '한국민족문화대백과',
            'domain': 'encykorea.aks.ac.kr',
            'level': 'preferred',
          },
          {
            'sourceId': 4,
            'name': 'NASA',
            'domain': 'nasa.gov',
            'level': 'preferred',
          },
        ]);
      }
      if (path == '/me/inquiries') {
        return json([
          for (var i = 0; i < sampleInquiries.length; i++)
            {
              'id': 'i-$i',
              'type': sampleInquiries[i].kind,
              'reason': null,
              'status': sampleInquiries[i].status.label,
              'replyCount': sampleInquiries[i].reply == null ? 0 : 1,
              'createdAt': DateTime.now().toUtc().toIso8601String(),
            },
        ]);
      }
      if (path.startsWith('/me/inquiries/i-')) {
        final q =
            sampleInquiries[int.parse(
              path.substring('/me/inquiries/i-'.length),
            )];
        return json({
          'id': 'i-${q.id}',
          'type': q.kind,
          'reason': null,
          'cardId': null,
          'body': q.text,
          'status': q.status.label,
          'createdAt': DateTime.now().toUtc().toIso8601String(),
          'replies': [
            if (q.reply != null)
              {
                'body': q.reply,
                'createdAt': DateTime.now().toUtc().toIso8601String(),
              },
          ],
        });
      }
      if (path == '/categories') {
        return json([
          {'id': 1, 'name': '과학'},
          {'id': 2, 'name': '역사'},
          {'id': 3, 'name': '동물'},
        ]);
      }
      if (path == '/cards') {
        final cards = [
          for (final c in fakeCards)
            if (markdown) {...c, 'shortBody': fakeMarkdown} else c,
        ];
        return json({'items': empty ? [] : cards, 'nextCursor': null});
      }
      if (path == '/me/likes') return json(<Object>[]);
      if (path.startsWith('/cards/card-') && !path.contains('/', 7)) {
        final i = int.parse(path.substring('/cards/card-'.length));
        return json({
          'card': fakeCard(i),
          'body': markdown
              ? fakeMarkdown
              : inlineImages && i == 1
              ? fakeInlineBody
              : '본문 첫 문단\n본문 둘째 문단',
          'images': inlineImages && i == 1
              ? [
                  {
                    'n': 1,
                    'url': 'https://example.test/in1.jpg',
                    'author': '김작가',
                    'license': 'CC0',
                    'sourceUrl': null,
                  },
                ]
              : <Object>[],
          'liked': false,
          // 마지막 카드는 출처와 태그가 없습니다.
          'tags': i == 7 ? <String>[] : ['바다', '생물'],
          'sources': i == 7
              ? <Object>[]
              : [
                  {
                    'name': '위키백과',
                    'domain': 'ko.wikipedia.org',
                    'url': 'https://ko.wikipedia.org/wiki/test',
                    'title': '문서',
                  },
                  {
                    'name': 'nasa',
                    'domain': 'nasa.gov',
                    'url': null,
                    'title': null,
                  },
                ],
        });
      }
      // trending, top-liked, search, related
      return json(empty ? <Object>[] : fakeCards);
    }
    if (request.method == 'POST' && path == '/auth/refresh') {
      return json({
        'accessToken': 'fake-access',
        'refreshToken': 'fake-refresh',
        'tokenType': 'Bearer',
      });
    }
    return http.Response('', 204);
  });
}

/// 섞어도 순서가 그대로인 난수(List.shuffle은 nextInt(i)가 i - 1이면 아무것도 안 바꿉니다).
class KeepOrderRandom implements Random {
  @override
  int nextInt(int max) => max - 1;
  @override
  bool nextBool() => false;
  @override
  double nextDouble() => 0;
}

class FakeAuth implements AuthService {
  @override
  Future<bool> restore() async => false;
  @override
  Future<bool> signIn() async => true;
  @override
  Future<bool> refresh() async => false;
  @override
  Future<void> signOut() async {}
}

/// 테스트에서 서버와 구글 로그인을 가짜로 바꿉니다.
List<Override> apiOverrides({
  bool empty = false,
  List<String>? log,
  bool brokenImages = false,
  bool markdown = false,
  bool inlineImages = false,
  Random? random,
  Object? imageError,
  int failReports = 0,
}) => [
  // 테스트는 그림을 내려받지 않습니다. 깨진 그림의 오류는 기본이 404입니다.
  cardImageBuilderProvider.overrideWithValue(
    (url, placeholder, error) => Builder(
      builder: brokenImages
          ? (context) => error(
              context,
              imageError ??
                  HttpExceptionWithStatus(
                    404,
                    'not found',
                    uri: Uri.parse(url),
                  ),
            )
          : (_) => Text('그림 $url'),
    ),
  ),
  apiClientProvider.overrideWithValue(
    ApiClient(
      client: fakeHttp(
        empty: empty,
        log: log,
        markdown: markdown,
        inlineImages: inlineImages,
        failReports: failReports,
      ),
    ),
  ),
  authServiceProvider.overrideWithValue(FakeAuth()),
  randomProvider.overrideWithValue(random ?? KeepOrderRandom()),
];
