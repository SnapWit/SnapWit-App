import 'package:flutter_test/flutter_test.dart';
import 'package:snapwit/shared/markdown_body.dart';

List<(BodyBlockKind, String)> _parse(String source) => [
  for (final b in parseBody(source)) (b.kind, b.text),
];

void main() {
  test('소제목, 상자, 첫 문단을 나눈다', () {
    expect(_parse('첫 **굵게**\r\n\r\n## 제목\r\n> 하나\r\n> 둘\r\n\r\n> 셋\r\n끝'), [
      (BodyBlockKind.lead, '첫 **굵게**'),
      (BodyBlockKind.heading, '제목'),
      (BodyBlockKind.callout, '하나\n둘'),
      (BodyBlockKind.callout, '셋'),
      (BodyBlockKind.paragraph, '끝'),
    ]);
  });

  test('표시가 없는 글은 모두 보통 문단이다', () {
    expect(_parse('가\n\n나'), [
      (BodyBlockKind.paragraph, '가'),
      (BodyBlockKind.paragraph, '나'),
    ]);
    expect(_parse(''), isEmpty);
  });
}
