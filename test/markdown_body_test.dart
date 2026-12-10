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

  test('본문 그림 줄은 번호와 설명으로 나뉘고 첫 문단 강조를 가리지 않는다', () {
    final blocks = parseBody(
      '[[img:1|표지]]\n\n첫 **문단**\n\n[[img:2]]\n\n[[img:x]]',
    );
    expect(blocks.map((b) => b.kind), [
      BodyBlockKind.image,
      BodyBlockKind.lead,
      BodyBlockKind.image,
      BodyBlockKind.paragraph,
    ]);
    expect(blocks[0].n, 1);
    expect(blocks[0].text, '표지');
    expect(blocks[2].n, 2);
    expect(blocks[2].text, '');
  });

  test('표시가 없는 글은 모두 보통 문단이다', () {
    expect(_parse('가\n\n나'), [
      (BodyBlockKind.paragraph, '가'),
      (BodyBlockKind.paragraph, '나'),
    ]);
    expect(_parse(''), isEmpty);
  });

  test('목록, 표, 가로줄을 알아본다', () {
    expect(
      _parse('- 가\n- 나\n1. 하나\n2. 둘\n| 이름 | 값 |\n|---|---|\n| a | 1 |\n---'),
      [
        (BodyBlockKind.bullets, '가\n나'),
        (BodyBlockKind.numbers, '하나\n둘'),
        (BodyBlockKind.table, '| 이름 | 값 |\n| a | 1 |'),
        (BodyBlockKind.rule, ''),
      ],
    );
  });
}
