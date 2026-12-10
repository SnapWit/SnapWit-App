class CardSource {
  const CardSource(this.initial, this.name, this.domain, [this.tag, this.link]);

  /// 서버 상세 응답의 출처 `{name, domain, url, title}`.
  factory CardSource.fromJson(Map<String, dynamic> json) {
    final domain = '${json['domain'] ?? ''}';
    final given = '${json['name'] ?? ''}'.trim();
    final name = given.isEmpty ? domain : given;
    return CardSource(
      name.isEmpty ? '?' : String.fromCharCode(name.runes.first).toUpperCase(),
      name,
      domain,
      null,
      json['url'] as String?,
    );
  }

  final String initial;
  final String name;
  final String domain;

  /// '필수', '권유' 또는 없음.
  final String? tag;

  /// 참고한 글의 주소. 없으면 null.
  final String? link;

  /// 글 주소가 웹 주소면 그 글을, 아니면 사이트 첫 화면을 엽니다.
  Uri get url {
    final article = Uri.tryParse(link ?? '');
    return article != null &&
            (article.isScheme('https') || article.isScheme('http'))
        ? article
        : Uri.https(domain);
  }
}

/// 카드 그림의 출처 표시. 항목마다 없을 수 있습니다.
class ImageCredit {
  const ImageCredit({this.author, this.license, this.sourceUrl});

  final String? author;
  final String? license;
  final String? sourceUrl;
}

/// 본문 사이에 들어가는 그림. 본문의 `[[img:n|설명]]` 줄이 [n]으로 가리킵니다.
class BodyImage {
  const BodyImage({required this.n, required this.url, this.credit});

  final int n;
  final String url;
  final ImageCredit? credit;

  static BodyImage? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final n = (json['n'] as num?)?.toInt();
    final url = _text(json['url']);
    if (n == null || url == null) return null;
    return BodyImage(
      n: n,
      url: url,
      credit: ImageCredit(
        author: _text(json['author']),
        license: _text(json['license']),
        sourceUrl: _text(json['sourceUrl']),
      ),
    );
  }
}

/// 빈 글자는 없는 것으로 봅니다.
String? _text(Object? value) {
  final text = '${value ?? ''}'.trim();
  return text.isEmpty ? null : text;
}

class TriviaCard {
  const TriviaCard({
    required this.id,
    required this.title,
    required this.categories,
    required this.oneLine,
    required this.summary,
    required this.shortBody,
    required this.point,
    required this.body,
    required this.sources,
    required this.views,
    required this.likes,
    this.tags = const [],
    this.imageUrl,
    this.imageCredit,
    this.images = const [],
    this.rawBody,
    this.rawShortBody,
    this.keyword,
    this.newLabel,
  });

  final String id;
  final String title;
  final List<String> categories;
  final String oneLine;
  final List<String> summary;
  final List<String> shortBody;
  final String point;
  final List<String> body;
  final List<CardSource> sources;
  final int views;
  final int likes;

  /// 상세 응답에만 있습니다.
  final List<String> tags;

  /// 그림이 없거나 깨진 것으로 표시되면 null.
  final String? imageUrl;
  final ImageCredit? imageCredit;

  /// 본문 사이의 그림(상세 응답에만 있음).
  final List<BodyImage> images;

  /// 대표 그림과 본문 그림의 출처를 차례로 모읍니다.
  List<ImageCredit> get photoCredits => [
    if (imageUrl != null && imageCredit != null) imageCredit!,
    for (final i in images) ?i.credit,
  ];

  /// 서버가 보낸 마크다운 원문. 빈 줄까지 그대로입니다.
  final String? rawBody;
  final String? rawShortBody;

  String get bodyText => rawBody ?? body.join('\n');
  String get shortBodyText => rawShortBody ?? shortBody.join('\n');
  final String? keyword;

  /// 새로 올라온 카드의 "방금" 같은 표시.
  final String? newLabel;

  /// 서버 카드 목록/상세 응답(JSON)을 카드로 바꿉니다. [categoryNames]는 카테고리 id → 이름.
  factory TriviaCard.fromJson(
    Map<String, dynamic> json,
    Map<int, String> categoryNames, {
    String? body,
    List<dynamic>? tags,
    List<dynamic>? sources,
    List<dynamic>? images,
  }) {
    List<String> paragraphs(String? text) => [
      for (final p in (text ?? '').split('\n'))
        if (p.trim().isNotEmpty) p.trim(),
    ];
    final summary = [
      for (final line in (json['summary'] as List? ?? const []))
        if ('$line'.trim().isNotEmpty) '$line',
    ];
    final created = DateTime.tryParse('${json['createdAt']}');
    final categoryId = json['categoryId'] as int?;
    final credit = json['imageCredit'] as Map<String, dynamic>?;
    return TriviaCard(
      id: '${json['id']}',
      title: '${json['title']}',
      categories: [categoryNames[categoryId] ?? '기타'],
      oneLine: summary.isEmpty ? '' : summary.first,
      summary: summary,
      shortBody: paragraphs(json['shortBody'] as String?),
      point: '${json['point'] ?? ''}',
      body: paragraphs(body ?? json['shortBody'] as String?),
      // 출처와 태그는 상세 응답에만 있습니다.
      sources: [
        for (final s in sources ?? const [])
          CardSource.fromJson(s as Map<String, dynamic>),
      ],
      tags: [
        for (final t in tags ?? const [])
          if ('$t'.trim().isNotEmpty) '$t'.trim(),
      ],
      views: (json['viewCount'] as num?)?.toInt() ?? 0,
      likes: (json['likeCount'] as num?)?.toInt() ?? 0,
      newLabel: _newLabel(created),
      rawBody: body ?? json['shortBody'] as String?,
      rawShortBody: json['shortBody'] as String?,
      images: [for (final i in images ?? const []) ?BodyImage.fromJson(i)],
      imageUrl: _text(json['imageUrl']),
      imageCredit: credit == null
          ? null
          : ImageCredit(
              author: _text(credit['author']),
              license: _text(credit['license']),
              sourceUrl: _text(credit['sourceUrl']),
            ),
    );
  }

  /// 카드를 아직 못 받았을 때 보여 주는 빈 카드.
  factory TriviaCard.placeholder(String id) => TriviaCard(
    id: id,
    title: '카드를 불러오는 중이에요',
    categories: const ['기타'],
    oneLine: '',
    summary: const [],
    shortBody: const [],
    point: '',
    body: const [],
    sources: const [],
    views: 0,
    likes: 0,
  );

  static String? _newLabel(DateTime? created) {
    if (created == null) return null;
    final age = DateTime.now().difference(created);
    if (age.inMinutes < 60) return '방금';
    if (age.inHours < 24) return '오늘';
    return null;
  }

  String get category => categories.first;
  String get categoryLine => categories.join(' · ');
  String get preview => summary.join(' ');
}

class CardGroup {
  const CardGroup(this.id, this.name, this.cardIds);

  final int id;
  final String name;
  final List<String> cardIds;

  CardGroup copyWith({String? name, List<String>? cardIds}) =>
      CardGroup(id, name ?? this.name, cardIds ?? this.cardIds);
}

class ViewedEntry {
  const ViewedEntry(this.cardId, this.at, {this.serverId});

  final String cardId;
  final DateTime at;

  /// 서버 기록의 id. 이 기기에서만 본 것이면 null입니다.
  final String? serverId;
}

class Question {
  const Question({
    required this.title,
    required this.text,
    required this.answers,
    required this.explanation,
    this.cardId,
    this.isOx = true,
    this.id,
  });

  /// 서버 문제의 id. 이 기기의 연습 문제이면 null입니다.
  final String? id;

  /// 기록 목록과 복습에서 쓰는 짧은 제목.
  final String title;
  final String text;

  /// 정답. 첫 번째를 대표 정답으로 보여 줍니다.
  final List<String> answers;
  final String explanation;
  final String? cardId;
  final bool isOx;

  String get answer => answers.isEmpty ? '' : answers.first;

  /// 서버가 채점해 정답과 해설을 알려 준 뒤의 문제.
  Question graded(
    String correctAnswer,
    String? explanation, {
    String? cardId,
  }) => Question(
    id: id,
    title: title,
    text: text,
    answers: [correctAnswer],
    explanation: explanation ?? '',
    cardId: cardId ?? this.cardId,
    isOx: isOx,
  );

  /// 띄어쓰기와 대소문자는 무시합니다.
  bool accepts(String input) {
    String normalize(String s) => s.replaceAll(RegExp(r'\s'), '').toLowerCase();
    return answers.any((a) => normalize(a) == normalize(input));
  }
}

class SolvedEntry {
  const SolvedEntry(
    this.id,
    this.question,
    this.myAnswer,
    this.at, {
    this.serverId,
    this.verdict,
  });

  final int id;
  final Question question;
  final String myAnswer;
  final DateTime at;

  /// 서버 기록의 id. 이 기기에서만 푼 것이면 null입니다.
  final String? serverId;

  /// 서버가 채점한 결과. 없으면 이 기기에서 채점합니다.
  final bool? verdict;

  bool get correct => verdict ?? question.accepts(myAnswer);
}

class SourceSite {
  const SourceSite(this.name, this.domain, {this.custom = false});

  final String name;
  final String domain;
  final bool custom;
}

enum InquiryStatus {
  answered('답변', '답변 도착'),
  received('접수', '접수됨'),
  resolved('해결', '해결됨');

  const InquiryStatus(this.label, this.section);

  final String label;
  final String section;
}

class Inquiry {
  const Inquiry({
    required this.id,
    required this.kind,
    required this.text,
    required this.status,
    this.reply,
    this.cardId,
  });

  final int id;
  final String kind;
  final String text;
  final InquiryStatus status;
  final String? reply;
  final String? cardId;
}
