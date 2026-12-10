import 'api_client.dart';

/// `/quiz/today`의 문제 한 개. 정답은 서버가 내려주지 않습니다.
class QuizItem {
  const QuizItem({
    required this.id,
    required this.cardId,
    required this.isOx,
    required this.question,
    required this.shortTitle,
    this.hint,
  });

  factory QuizItem.fromJson(Map<String, dynamic> j) => QuizItem(
    id: '${j['id']}',
    cardId: j['cardId'] as String?,
    isOx: j['type'] == 'ox',
    question: '${j['question']}',
    shortTitle: '${j['shortTitle'] ?? j['question']}',
    hint: j['hint'] as String?,
  );

  final String id;
  final String? cardId;
  final bool isOx;
  final String question;
  final String shortTitle;
  final String? hint;
}

class QuizToday {
  const QuizToday(this.limit, this.solved, this.rewardClaimed, this.quizzes);

  final int limit;
  final int solved;
  final bool rewardClaimed;
  final List<QuizItem> quizzes;
}

class AttemptResult {
  const AttemptResult({
    required this.correct,
    required this.correctAnswer,
    required this.explanation,
    this.cardId,
  });

  factory AttemptResult.fromJson(Map<String, dynamic> j) => AttemptResult(
    correct: j['correct'] == true,
    correctAnswer: '${j['correctAnswer']}',
    explanation: j['explanation'] as String?,
    cardId: j['cardId'] as String?,
  );

  final bool correct;
  final String correctAnswer;
  final String? explanation;
  final String? cardId;
}

class AttemptItem {
  const AttemptItem({
    required this.id,
    required this.quizId,
    required this.shortTitle,
    required this.question,
    required this.myAnswer,
    required this.correct,
    required this.solvedAt,
    this.cardId,
    this.correctAnswer,
    this.explanation,
  });

  final String id;
  final String quizId;
  final String shortTitle;
  final String question;
  final String myAnswer;
  final bool correct;
  final DateTime solvedAt;
  final String? cardId;
  final String? correctAnswer;
  final String? explanation;
}

class HistoryItem {
  const HistoryItem(this.id, this.cardId, this.viewedAt);

  final String id;
  final String cardId;
  final DateTime viewedAt;
}

class SourceItem {
  const SourceItem(this.id, this.name, this.domain);

  final int id;
  final String name;
  final String domain;
}

/// 내가 고른 출처: [required]이면 필수, 아니면 권유(preferred).
class SourcePref {
  const SourcePref(this.sourceId, this.required);

  final int sourceId;
  final bool required;
}

class InquiryItem {
  const InquiryItem({
    required this.id,
    required this.type,
    required this.body,
    required this.status,
    this.cardId,
    this.reply,
  });

  final String id;
  final String type;
  final String body;

  /// 접수, 답변, 해결.
  final String status;
  final String? cardId;
  final String? reply;
}

/// 로그인한 사용자의 퀴즈, 기록, 문의, 관심 분야, 출처 설정, 탈퇴 API.
class MeApi {
  MeApi(this._api);

  final ApiClient _api;

  static Map<String, dynamic> _map(Object? json) =>
      json as Map<String, dynamic>;

  // 내 정보
  Future<bool> historyPaused() async =>
      _map(await _api.get('/me'))['historyPaused'] == true;

  Future<void> setHistoryPaused(bool paused) =>
      _api.send('PATCH', '/me', body: {'history_paused': paused});

  /// 탈퇴: 서버에 있는 내 데이터를 모두 지웁니다.
  Future<void> deleteAccount() => _api.delete('/me');

  // 퀴즈
  Future<QuizToday> quizToday() async {
    final j = _map(await _api.get('/quiz/today'));
    return QuizToday(
      j['limit'] as int,
      j['solved'] as int,
      j['rewardClaimed'] == true,
      [
        for (final q in (j['quizzes'] as List).cast<Map<String, dynamic>>())
          QuizItem.fromJson(q),
      ],
    );
  }

  Future<AttemptResult> attempt(String quizId, String answer) async {
    final j = _map(
      await _api.post('/quiz/$quizId/attempt', body: {'answer': answer}),
    );
    return AttemptResult.fromJson(j);
  }

  /// 손님용 채점: 로그인 없이 정답을 확인합니다. 기록과 하루 횟수는 쌓이지 않습니다.
  Future<AttemptResult> check(String quizId, String answer) async {
    final j = _map(
      await _api.post(
        '/quiz/$quizId/check',
        body: {'answer': answer},
        auth: false,
      ),
    );
    return AttemptResult.fromJson(j);
  }

  /// 보상형 광고를 본 뒤 하루 한 번 10문제를 더 엽니다.
  Future<void> claimReward() => _api.post('/quiz/reward');

  Future<List<AttemptItem>> attempts({int limit = 100}) async {
    final list =
        await _api.get('/me/attempts', query: {'limit': limit}) as List;
    return [
      for (final a in list.cast<Map<String, dynamic>>())
        AttemptItem(
          id: '${a['id']}',
          quizId: '${a['quizId']}',
          shortTitle: '${a['shortTitle'] ?? a['question']}',
          question: '${a['question']}',
          myAnswer: '${a['myAnswer']}',
          correct: a['correct'] == true,
          solvedAt: DateTime.parse('${a['solvedAt']}').toLocal(),
          cardId: a['cardId'] as String?,
          correctAnswer: a['correctAnswer'] as String?,
          explanation: a['explanation'] as String?,
        ),
    ];
  }

  Future<void> deleteAttempt(String id) => _api.delete('/me/attempts/$id');
  Future<void> deleteAllAttempts() => _api.delete('/me/attempts');

  // 본 정보
  Future<List<HistoryItem>> history({int limit = 100}) async {
    final j = _map(await _api.get('/me/history', query: {'limit': limit}));
    return [
      for (final h in (j['items'] as List).cast<Map<String, dynamic>>())
        HistoryItem(
          '${h['id']}',
          '${h['cardId']}',
          DateTime.parse('${h['viewedAt']}').toLocal(),
        ),
    ];
  }

  Future<void> deleteHistory(String id) => _api.delete('/me/history/$id');
  Future<void> deleteAllHistory() => _api.delete('/me/history');

  // 관심 분야(카테고리 id)
  Future<List<int>> interests() async => [
    for (final id in await _api.get('/me/interests') as List) id as int,
  ];

  Future<void> setInterests(List<int> categoryIds) =>
      _api.put('/me/interests', body: {'categoryIds': categoryIds});

  // 출처
  Future<List<SourceItem>> sources() async => [
    for (final s
        in (await _api.get('/sources') as List).cast<Map<String, dynamic>>())
      SourceItem(s['id'] as int, '${s['name']}', '${s['domain']}'),
  ];

  Future<List<SourcePref>> sourcePrefs() async => [
    for (final p in (await _api.get(
      '/me/source-prefs',
    ) as List).cast<Map<String, dynamic>>())
      SourcePref(p['sourceId'] as int, p['level'] == 'required'),
  ];

  Future<void> setSourcePref(int sourceId, {required bool required}) =>
      _api.put(
        '/me/source-prefs/$sourceId',
        body: {'level': required ? 'required' : 'preferred'},
      );

  Future<void> removeSourcePref(int sourceId) =>
      _api.delete('/me/source-prefs/$sourceId');

  /// 목록에 없는 사이트를 검수 대기로 보냅니다.
  Future<void> requestSource(String domain) =>
      _api.post('/sources/request', body: {'domain': domain});

  // 문의
  Future<void> sendInquiry(
    String type,
    String body, {
    String? cardId,
    String? replyEmail,
  }) => _api.post(
    '/inquiries',
    body: {
      'type': type,
      'body': body,
      'cardId': ?cardId,
      if (replyEmail != null && replyEmail.isNotEmpty) 'replyEmail': replyEmail,
    },
  );

  Future<List<InquiryItem>> inquiries() async {
    final list = (await _api.get('/me/inquiries') as List)
        .cast<Map<String, dynamic>>();
    return Future.wait([
      for (final i in list)
        () async {
          final d = _map(await _api.get('/me/inquiries/${i['id']}'));
          final replies = (d['replies'] as List).cast<Map<String, dynamic>>();
          return InquiryItem(
            id: '${i['id']}',
            type: '${d['type']}',
            body: '${d['body']}',
            status: '${d['status']}',
            cardId: d['cardId'] as String?,
            reply: replies.isEmpty ? null : '${replies.last['body']}',
          );
        }(),
    ]);
  }
}
