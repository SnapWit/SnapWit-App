import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snapwit/data/models.dart';
import 'package:snapwit/shared/card_image.dart';
import 'package:snapwit/shared/widgets.dart';

import 'fake_api.dart';

TriviaCard _card(int i) => TriviaCard.fromJson(fakeCard(i), const {});

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  List<String>? log,
  bool brokenImages = false,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: apiOverrides(log: log, brokenImages: brokenImages),
      child: MaterialApp(home: Scaffold(body: child)),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(CardImage.reported.clear);

  testWidgets('그림이 있으면 그림과 출처 표시를 보여 준다', (tester) async {
    final card = _card(1);
    await _pump(
      tester,
      Column(children: [CardImage(card), CardImageCredit(card.imageCredit!)]),
    );
    expect(find.text('그림 https://example.test/1.jpg'), findsOneWidget);
    expect(find.text('사진: 홍길동 · CC BY 4.0 ↗'), findsOneWidget);
  });

  testWidgets('출처 표시는 있는 항목만 보여 준다', (tester) async {
    await _pump(
      tester,
      const Column(
        children: [
          CardImageCredit(ImageCredit(license: 'CC0')),
          CardImageCredit(ImageCredit()),
        ],
      ),
    );
    expect(find.text('사진: CC0'), findsOneWidget);
    expect(find.byType(Text), findsOneWidget);
  });

  testWidgets('그림이 없으면 빈 그림만 보여 주고 알리지 않는다', (tester) async {
    final log = <String>[];
    await _pump(tester, CardImage(_card(2)), log: log, brokenImages: true);
    expect(find.byType(AppIcon), findsOneWidget);
    expect(log, isEmpty);
  });

  testWidgets('깨진 그림은 카드마다 한 번만 알린다', (tester) async {
    final log = <String>[];
    for (var i = 0; i < 2; i++) {
      await _pump(tester, CardImage(_card(1)), log: log, brokenImages: true);
      expect(find.byType(AppIcon), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }
    expect(log, ['/api/v1/cards/card-1/image-report']);
  });
}
