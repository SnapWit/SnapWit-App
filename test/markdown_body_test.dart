import 'package:flutter/material.dart';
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

  test('큰 숫자는 이어 쓰면 둘까지 한 줄로 묶인다', () {
    final blocks = parseBody(
      '[[big:3|개|카드]]\n[[big:5]]\n[[big:7]]\n\n[[big:9]]',
    );
    expect(blocks.map((b) => b.kind), everyElement(BodyBlockKind.big));
    expect(blocks.map((b) => b.text.split('\n').length), [2, 1, 1]);
  });

  test('상자 종류와 모르는 표기', () {
    final blocks = parseBody(
      '> [!잠깐]\n> 내용\n\n> [!오해]\n> ~~틀림~~ 바로잡기\n\n> [!몰라]\n> 글\n\n[[foo:x]] 끝',
    );
    expect(blocks[0].tone, CalloutTone.wait);
    expect(blocks[0].text, '내용');
    expect(blocks[1].tone, CalloutTone.myth);
    expect(blocks[2].tone, CalloutTone.info);
    expect(blocks[3].text, 'foo:x 끝');
  });

  testWidgets('상세는 상자 제목을 보이고 숏츠는 상세 전용 항목을 건너뛴다', (tester) async {
    const text = '## 제목\n\n[[big:3|개|카드]]\n\n> [!잠깐]\n> 내용\n\n> 일반';
    Future<void> show({required bool compact}) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: MarkdownBody(text, compact: compact),
          ),
        ),
      ),
    );
    await show(compact: false);
    expect(find.text('잠깐'), findsOneWidget);
    expect(find.text('알아 두세요'), findsOneWidget);
    expect(find.textContaining('카드'), findsOneWidget);
    await show(compact: true);
    expect(find.text('잠깐'), findsNothing);
    expect(find.text('제목'), findsNothing);
    expect(find.text('알아 두세요'), findsOneWidget);
  });
}
