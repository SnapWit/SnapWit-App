import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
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
  Object? imageError,
  int failReports = 0,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: apiOverrides(
        log: log,
        brokenImages: brokenImages,
        imageError: imageError,
        failReports: failReports,
      ),
      child: MaterialApp(home: Scaffold(body: child)),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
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

  testWidgets('깨진 그림(404)은 알리고, 같은 그림은 다시 알리지 않는다', (tester) async {
    final log = <String>[];
    // 같은 앱(같은 세션)에서 그림을 두 번 다시 그려도 한 번만 알린다.
    await tester.pumpWidget(
      ProviderScope(
        overrides: apiOverrides(log: log, brokenImages: true),
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [CardImage(_card(1)), CardImage(_card(1))],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AppIcon), findsNWidgets(2));
    expect(log, ['/api/v1/cards/card-1/image-report']);
  });

  for (final status in const [403, 404, 410]) {
    testWidgets('상태 $status는 깨진 그림으로 알린다', (tester) async {
      final log = <String>[];
      await _pump(
        tester,
        CardImage(_card(1)),
        log: log,
        brokenImages: true,
        imageError: HttpExceptionWithStatus(
          status,
          'gone',
          uri: Uri.parse('https://example.test/1.jpg'),
        ),
      );
      expect(log, ['/api/v1/cards/card-1/image-report']);
    });
  }

  for (final error in <Object>[
    const SocketException('offline'),
    TimeoutException('slow'),
    HttpExceptionWithStatus(
      500,
      'server',
      uri: Uri.parse('https://example.test/1.jpg'),
    ),
  ]) {
    testWidgets('네트워크·서버 오류(${error.runtimeType})는 알리지 않고 자리만 보여 준다', (
      tester,
    ) async {
      final log = <String>[];
      await _pump(
        tester,
        CardImage(_card(1)),
        log: log,
        brokenImages: true,
        imageError: error,
      );
      expect(find.byType(AppIcon), findsOneWidget);
      expect(log, isEmpty);
    });
  }

  testWidgets('알리지 못하면 기록하지 않고 다시 그릴 때 한 번 더 알린다', (tester) async {
    final log = <String>[];
    final overrides = apiOverrides(
      log: log,
      brokenImages: true,
      failReports: 1,
    );
    Widget app(Key key) => ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        home: Scaffold(body: CardImage(_card(1), key: key)),
      ),
    );
    await tester.pumpWidget(app(const ValueKey('a')));
    await tester.pumpAndSettle();
    // 첫 신고는 서버가 500으로 답해 실패했다.
    expect(log, ['/api/v1/cards/card-1/image-report']);
    // 그림을 다시 그리면(같은 세션) 다시 시도하고, 성공하면 더는 하지 않는다.
    await tester.pumpWidget(app(const ValueKey('b')));
    await tester.pumpAndSettle();
    await tester.pumpWidget(app(const ValueKey('c')));
    await tester.pumpAndSettle();
    expect(log, [
      '/api/v1/cards/card-1/image-report',
      '/api/v1/cards/card-1/image-report',
    ]);
  });
}
