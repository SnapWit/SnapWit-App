/// 한글이 낱말 중간에서 줄바꿈되지 않게 글자 사이를 붙입니다.
String keepAll(String text) =>
    text.replaceAll(RegExp(r'(?<=\S)(?=\S)'), '\u2060');

/// 12000 → 1.2만, 2400 → 2.4천
String compactCount(int n) {
  String one(double v) => v.toStringAsFixed(1).replaceFirst('.0', '');
  if (n >= 10000) return '${one(n / 10000)}만';
  if (n >= 1000) return '${one(n / 1000)}천';
  return '$n';
}

int daysBefore(DateTime at, [DateTime? now]) {
  final n = now ?? DateTime.now();
  return DateTime.utc(
    n.year,
    n.month,
    n.day,
  ).difference(DateTime.utc(at.year, at.month, at.day)).inDays;
}

/// 날짜 구역 제목: 오늘, 어제, 11월 21일 토요일
String dayLabel(DateTime at) {
  final days = daysBefore(at);
  if (days == 0) return '오늘';
  if (days == 1) return '어제';
  const week = ['월', '화', '수', '목', '금', '토', '일'];
  return '${at.month}월 ${at.day}일 ${week[at.weekday - 1]}요일';
}

/// 본 시간: 방금 봄, 어제, 3일 전, 일주일 전
String agoLabel(DateTime at) {
  final days = daysBefore(at);
  if (days == 0) return '방금 봄';
  if (days == 1) return '어제';
  if (days < 7) return '$days일 전';
  if (days < 14) return '일주일 전';
  return '${at.month}월 ${at.day}일';
}

/// 오후 2:41
String clockLabel(DateTime at) {
  final hour = at.hour % 12 == 0 ? 12 : at.hour % 12;
  final minute = at.minute.toString().padLeft(2, '0');
  return '${at.hour < 12 ? '오전' : '오후'} $hour:$minute';
}
