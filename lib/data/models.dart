class CardSource {
  const CardSource(this.initial, this.name, this.domain, [this.tag]);

  final String initial;
  final String name;
  final String domain;

  /// '필수', '권유' 또는 없음.
  final String? tag;

  Uri get url => Uri.https(domain);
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
    this.keyword,
    this.newLabel,
  });

  final int id;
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
  final String? keyword;

  /// 새로 올라온 카드의 "방금" 같은 표시.
  final String? newLabel;

  String get category => categories.first;
  String get categoryLine => categories.join(' · ');
  String get preview => summary.join(' ');
}

class CardGroup {
  const CardGroup(this.id, this.name, this.cardIds);

  final int id;
  final String name;
  final List<int> cardIds;

  CardGroup copyWith({String? name, List<int>? cardIds}) =>
      CardGroup(id, name ?? this.name, cardIds ?? this.cardIds);
}

class ViewedEntry {
  const ViewedEntry(this.cardId, this.at);

  final int cardId;
  final DateTime at;
}

class Question {
  const Question({
    required this.title,
    required this.text,
    required this.answers,
    required this.explanation,
    this.cardId,
    this.isOx = true,
  });

  /// 기록 목록과 복습에서 쓰는 짧은 제목.
  final String title;
  final String text;

  /// 정답. 첫 번째를 대표 정답으로 보여 줍니다.
  final List<String> answers;
  final String explanation;
  final int? cardId;
  final bool isOx;

  String get answer => answers.first;

  /// 띄어쓰기와 대소문자는 무시합니다.
  bool accepts(String input) {
    String normalize(String s) => s.replaceAll(RegExp(r'\s'), '').toLowerCase();
    return answers.any((a) => normalize(a) == normalize(input));
  }
}

class SolvedEntry {
  const SolvedEntry(this.id, this.question, this.myAnswer, this.at);

  final int id;
  final Question question;
  final String myAnswer;
  final DateTime at;

  bool get correct => question.accepts(myAnswer);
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
  final int? cardId;
}
