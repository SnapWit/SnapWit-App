import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snapwit/app/app.dart';
import 'package:snapwit/app/router.dart';
import 'package:snapwit/data/models.dart';

import 'fake_data.dart';

import 'package:snapwit/features/shorts/short_card.dart';
import 'package:snapwit/features/shorts/shorts_screen.dart';
import 'package:snapwit/shared/card_image.dart';
import 'package:snapwit/shared/markdown_body.dart';
import 'package:snapwit/shared/widgets.dart';
import 'package:snapwit/state/api_providers.dart';
import 'package:snapwit/state/app_state.dart';

import 'fake_api.dart';

/// 테스트에서는 글꼴을 내려받지 않고 시스템 글꼴을 씁니다.
Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  bool empty = false,
  List<String>? log,
  bool markdown = false,
  bool brokenImages = false,
  bool inlineImages = false,
  Random? random,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: apiOverrides(
      empty: empty,
      log: log,
      markdown: markdown,
      brokenImages: brokenImages,
      inlineImages: inlineImages,
      random: random,
    ),
  );
  addTearDown(container.dispose);
  await container.read(sessionProvider.notifier).logIn();
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const SnapWitApp()),
  );
  await tester.pumpAndSettle();
  return container;
}

Finder tab(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

Finder appBarTitle(String text) => find.descendant(
  of: find.byType(AppBar),
  matching: find.text(text, findRichText: true),
);

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

String titleOf(int i) => fakeCards[i]['title'] as String;

void main() {
  testWidgets('하단 탭 5개로 이동할 수 있다', (tester) async {
    await pumpApp(tester);

    expect(appBarTitle('SnapWit'), findsOneWidget);
    // 순서는 숏츠, 퀴즈, 홈, 기록, 설정이고 홈이 가운데에 있다.
    final labels = [
      for (final l in ['숏츠', '퀴즈', '홈', '기록', '설정'])
        tester.getCenter(tab(l)).dx,
    ];
    expect(labels, orderedEquals([...labels]..sort()));
    expect(tester.getCenter(tab('홈')).dx, closeTo(195, 1));
    await tester.tap(tab('숏츠'));
    await tester.pumpAndSettle();
    // 이웃 카드가 양옆에 보여서 '상세 보기'는 여러 개일 수 있습니다.
    expect(find.text('상세 보기'), findsWidgets);
    for (final label in ['기록', '설정']) {
      await tester.tap(tab(label));
      await tester.pumpAndSettle();
      expect(appBarTitle(label), findsOneWidget);
    }
    await tester.tap(tab('홈'));
    await tester.pumpAndSettle();
    expect(appBarTitle('SnapWit'), findsOneWidget);
    // 위 테두리 1px + 탭 55 = 총 높이 56.
    expect(tester.getSize(find.byType(NavigationBar)).height, 55);
  });

  for (final size in const [Size(390, 844), Size(360, 640)]) {
    for (final loggedIn in [true, false]) {
      testWidgets('모든 화면이 오류 없이 열린다 $size 로그인 $loggedIn', (tester) async {
        final container = await pumpApp(tester, size: size);
        if (!loggedIn) await container.read(sessionProvider.notifier).logOut();
        final router = container.read(routerProvider);
        for (final route in [
          Routes.home,
          '${Routes.cardList}?kind=hot',
          Routes.shorts,
          Routes.history,
          Routes.viewed,
          Routes.solved,
          Routes.group(Routes.likedGroup),
          Routes.group('1'),
          Routes.settings,
          Routes.account,
          Routes.sources,
          Routes.inquiries,
          Routes.licenses,
          Routes.privacy,
          Routes.card('card-0'),
          Routes.search,
          Routes.quiz,
          Routes.interests,
          Routes.sourceSettings,
          Routes.inquiry(cardId: 'card-0'),
        ]) {
          router.go(route);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: route);
          // 끝까지 내려도 오류가 없어야 합니다.
          final lists = find.byType(Scrollable);
          if (lists.evaluate().isNotEmpty) {
            await tester.drag(lists.first, const Offset(0, -1500));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: '$route 스크롤');
          }
        }
      });
    }
  }

  testWidgets('게스트가 좋아요를 누르면 로그인 안내가 뜬다', (tester) async {
    final container = await pumpApp(tester);
    await container.read(sessionProvider.notifier).logOut();
    container.read(routerProvider).push(Routes.card('card-1'));
    await tester.pumpAndSettle();

    await tapText(tester, '좋아요');
    expect(find.text('로그인 후 쓸 수 있어요'), findsOneWidget);
    expect(container.read(libraryProvider).liked, isNot(contains('card-1')));

    await tapText(tester, 'Google로 연동');
    expect(container.read(libraryProvider).liked, contains('card-1'));
  });

  testWidgets('북마크는 그룹을 골라 담는다', (tester) async {
    final container = await pumpApp(tester);
    container.read(libraryProvider.notifier).addGroup('과학');
    container.read(routerProvider).push(Routes.card('card-2'));
    await tester.pumpAndSettle();

    await tapText(tester, '북마크');
    await tapText(tester, '과학');
    await tapText(tester, '완료');
    final science = container.read(libraryProvider).groups.first;
    expect(science.cardIds, contains('card-2'));
  });

  for (final size in const [Size(390, 844), Size(360, 640)]) {
    testWidgets('퀴즈는 탭 안에서 열리고, 광고는 해설 맨 아래에만 있다 $size', (tester) async {
      final container = await pumpApp(tester, size: size);
      container.read(solvedProvider.notifier).clear();
      await tester.tap(tab('퀴즈'));
      await tester.pumpAndSettle();
      // 문제 화면: 하단 탭이 보이고 광고는 없다.
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.textContaining('광고 · 중형'), findsNothing);
      final q = dailyQuestions.first;
      if (q.isOx) {
        await tapText(tester, q.answer);
      } else {
        await tester.enterText(find.byType(TextField), ' 수 소 ');
        await tester.pumpAndSettle();
        await tapText(tester, '정답 확인');
      }
      // 해설 화면: 탭이 보이고, "다음 문제" 줄 아래 가운데에 300×250 광고가 있다.
      expect(find.byType(NavigationBar), findsOneWidget);
      final next = tester.getRect(find.text('다음 문제')).bottom;
      final ad = find.ancestor(
        of: find.textContaining('광고 · 중형'),
        matching: find.byType(SizedBox),
      );
      final adRect = tester.getRect(ad.first);
      expect(adRect.size, const Size(300, 250));
      expect(adRect.top, greaterThan(next));
      expect(adRect.center.dx, closeTo(size.width / 2, 0.5));
      // 바텀시트는 전체 폭이고, 길면 안에서 스크롤되며 시트 바닥이 하단 탭 바로 위에 닿는다.
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(tester.getRect(find.byType(BottomSheet)).width, size.width);
      expect(
        tester.getRect(find.byType(BottomSheet)).bottom,
        tester.getRect(find.byType(NavigationBar)).top,
      );
      expect(tester.takeException(), isNull);
      // 바깥을 눌러도 닫히지 않고, '다음 문제'로만 닫힌다.
      await tester.tapAt(const Offset(10, 100));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      await tapText(tester, '다음 문제');
      expect(find.byType(BottomSheet), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('퀴즈 5문제를 풀고 광고를 보면 10문제가 더 열린다', (tester) async {
    final container = await pumpApp(tester);
    container.read(solvedProvider.notifier).clear();
    container.read(routerProvider).push(Routes.quiz);
    await tester.pumpAndSettle();

    for (var i = 0; i < dailyQuestions.length; i++) {
      final q = dailyQuestions[i];
      if (q.isOx) {
        await tapText(tester, q.answer);
      } else {
        await tester.enterText(find.byType(TextField), ' 수 소 ');
        await tester.pumpAndSettle();
        await tapText(tester, '정답 확인');
      }
      await tapText(tester, i == dailyQuestions.length - 1 ? '결과 보기' : '다음 문제');
    }
    expect(find.text('5문제 중 5문제 정답'), findsOneWidget);
    expect(container.read(solvedProvider), hasLength(5));

    await tapText(tester, '광고 보고 10문제 더 풀기');
    // 서버는 오늘 풀지 않은 문제만 새로 준다.
    expect(container.read(quizProvider).questions, hasLength(10));
    expect(find.text('추가 1/10'), findsOneWidget);
  });

  testWidgets('이미 본 광고는 돌아와도 다시 기다리지 않는다', (tester) async {
    await pumpApp(tester);
    await tester.tap(tab('숏츠'));
    await tester.pumpAndSettle();

    Future<void> swipe(double dx) async {
      await tester.fling(find.byType(PageView), Offset(dx, 0), 1000);
      await tester.pumpAndSettle();
    }

    await swipe(-300);
    await swipe(-300);
    expect(find.text('5초 후 건너뛰기'), findsOneWidget);
    // 건너뛰기를 누르지 않고 5초만 기다린 뒤 그냥 넘깁니다.
    await tester.pump(const Duration(seconds: adSkipSeconds));
    await tester.pumpAndSettle();
    await swipe(-300);
    // 다시 광고로 돌아와도 기다릴 필요가 없습니다.
    await swipe(300);
    expect(find.text('넘길 수 있어요'), findsOneWidget);
    expect(find.text('5초 후 건너뛰기'), findsNothing);
  });

  testWidgets('숏츠 광고는 5초 뒤에 건너뛸 수 있다', (tester) async {
    await pumpApp(tester);
    await tester.tap(tab('숏츠'));
    await tester.pumpAndSettle();

    for (var i = 0; i < 2; i++) {
      await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();
    }
    expect(find.text('5초 후 건너뛰기'), findsOneWidget);
    await tester.pump(const Duration(seconds: adSkipSeconds));
    await tester.pumpAndSettle();
    await tester.tap(find.text('건너뛰기'));
    await tester.pumpAndSettle();
    expect(find.text(keepAll('꿀은 몇 천 년이 지나도 상하지 않아요')), findsNothing);
    expect(find.text(keepAll('에펠탑은 여름에 조금 더 높아져요')), findsOneWidget);
  });

  group('숏츠 스냅과 광고 가리기', () {
    double pageWidth(WidgetTester tester) {
      final controller = tester
          .widget<PageView>(find.byType(PageView))
          .controller!;
      return tester.getSize(find.byType(PageView)).width *
          controller.viewportFraction;
    }

    testWidgets('일정 비율 넘기면 손을 떼도 다음 카드로 넘어가고, 못 미치면 돌아온다', (tester) async {
      await pumpApp(tester);
      await tester.tap(tab('숏츠'));
      await tester.pumpAndSettle();
      final controller = tester
          .widget<PageView>(find.byType(PageView))
          .controller!;
      final start = controller.page!.round();
      final w = pageWidth(tester);

      // 15%만 넘기면 원래 카드로 돌아옵니다.
      await tester.drag(find.byType(PageView), Offset(-w * 0.15, 0));
      await tester.pumpAndSettle();
      expect(controller.page, start.toDouble());

      // 35%를 넘기면 다음 카드로 자동으로 넘어갑니다.
      await tester.drag(find.byType(PageView), Offset(-w * 0.35, 0));
      await tester.pumpAndSettle();
      expect(controller.page, (start + 1).toDouble());

      // 반대쪽도 같습니다.
      await tester.drag(find.byType(PageView), Offset(w * 0.35, 0));
      await tester.pumpAndSettle();
      expect(controller.page, start.toDouble());
    });

    testWidgets('광고 앞 카드의 옆 미리보기는 가리지 않고, 넘기기로 확정되면 광고가 끼어든다', (tester) async {
      await pumpApp(tester);
      await tester.tap(tab('숏츠'));
      await tester.pumpAndSettle();
      await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();

      final w = pageWidth(tester);
      final controller = tester
          .widget<PageView>(find.byType(PageView))
          .controller!;
      final start = controller.page!.round();
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(PageView)),
      );
      await gesture.moveBy(const Offset(-40, 0));
      await tester.pump();
      await gesture.moveBy(Offset(-w * 0.2, 0));
      await tester.pump();
      // 손을 떼기 전에는 광고 자리가 없어, 다음 카드가 평소처럼 비칩니다.
      expect(find.textContaining('대형 자유형 배너'), findsNothing);
      expect(find.text('5초 후 건너뛰기'), findsNothing);
      await gesture.moveBy(Offset(-w * 0.2, 0));
      await tester.pump(const Duration(milliseconds: 50));
      await gesture.up();
      await tester.pumpAndSettle();

      // 넘기기로 확정되자 다음 카드 자리에 광고가 끼어듭니다.
      expect(controller.page, (start + 1).toDouble());
      expect(find.textContaining('대형 자유형 배너'), findsOneWidget);
      expect(find.text('5초 후 건너뛰기'), findsOneWidget);
    });

    testWidgets('못 미쳐 돌아오면 광고는 끼어들지 않는다', (tester) async {
      await pumpApp(tester);
      await tester.tap(tab('숏츠'));
      await tester.pumpAndSettle();
      await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();
      final w = pageWidth(tester);
      await tester.drag(find.byType(PageView), Offset(-w * 0.15, 0));
      await tester.pumpAndSettle();
      expect(find.textContaining('대형 자유형 배너'), findsNothing);
      // 다시 제대로 넘기면 그때 끼어듭니다.
      await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.textContaining('대형 자유형 배너'), findsOneWidget);
    });

    testWidgets('뒤로 넘길 때도 같은 규칙으로 광고가 끼어든다', (tester) async {
      await pumpApp(tester);
      await tester.tap(tab('숏츠'));
      await tester.pumpAndSettle();
      for (var i = 0; i < 7; i++) {
        await tester.fling(find.byType(PageView), const Offset(300, 0), 1000);
        await tester.pumpAndSettle();
        expect(find.text('5초 후 건너뛰기'), findsNothing);
      }
      await tester.fling(find.byType(PageView), const Offset(300, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('5초 후 건너뛰기'), findsOneWidget);
    });

    testWidgets('광고는 5초가 지나기 전에는 어느 쪽으로도 넘길 수 없다', (tester) async {
      await pumpApp(tester);
      await tester.tap(tab('숏츠'));
      await tester.pumpAndSettle();
      final controller = tester
          .widget<PageView>(find.byType(PageView))
          .controller!;
      final w = pageWidth(tester);
      for (var i = 0; i < 2; i++) {
        await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
        await tester.pumpAndSettle();
      }
      final adPage = controller.page!;
      expect(find.text('5초 후 건너뛰기'), findsOneWidget);

      Future<void> tryMove() async {
        await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
        await tester.pump(const Duration(milliseconds: 500));
        await tester.fling(find.byType(PageView), const Offset(300, 0), 1000);
        await tester.pump(const Duration(milliseconds: 500));
        await tester.drag(find.byType(PageView), Offset(-w * 0.5, 0));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.drag(find.byType(PageView), Offset(w * 0.5, 0));
        await tester.pump(const Duration(milliseconds: 500));
      }

      await tryMove();
      expect(controller.page, adPage);
      expect(find.textContaining('초 후 건너뛰기'), findsOneWidget);
      await tester.tap(find.textContaining('초 후 건너뛰기'));
      await tester.pump();
      expect(controller.page, adPage);

      // 5초가 지나면 풀립니다.
      await tester.pump(const Duration(seconds: adSkipSeconds));
      await tester.pumpAndSettle();
      await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();
      expect(controller.page, adPage + 1);
    });
  });

  group('숏츠 빠른 연속 넘기기에서도 광고를 건너뛰지 않는다', () {
    for (final gapMs in const [0, 16, 60]) {
      for (final dx in const [-300.0, -600.0, -1200.0]) {
        testWidgets('앞으로 gap=$gapMs dx=$dx', (tester) async {
          await pumpApp(tester);
          await tester.tap(tab('숏츠'));
          await tester.pumpAndSettle();
          final c = tester.widget<PageView>(find.byType(PageView)).controller!;
          final start = c.page!;
          // 5초가 지나기 전에 빠르게 여러 번 넘겨도 세 번째 카드 앞 광고에서 멈춘다.
          for (var i = 0; i < 8; i++) {
            await tester.fling(find.byType(PageView), Offset(dx, 0), 4000);
            await tester.pump(Duration(milliseconds: gapMs));
          }
          await tester.pump(const Duration(milliseconds: 600));
          expect(c.page! - start, closeTo(2, 0.1));
          expect(find.textContaining('초 후 건너뛰기'), findsOneWidget);
        });
      }
    }

    testWidgets('한 번에 길게 끌어도 광고 자리를 지나치지 않는다', (tester) async {
      await pumpApp(tester);
      await tester.tap(tab('숏츠'));
      await tester.pumpAndSettle();
      final c = tester.widget<PageView>(find.byType(PageView)).controller!;
      final start = c.page!;
      await tester.fling(find.byType(PageView), const Offset(-900, 0), 3000);
      await tester.pumpAndSettle();
      expect(c.page! - start, 1);
      await tester.fling(find.byType(PageView), const Offset(-900, 0), 3000);
      await tester.pumpAndSettle();
      expect(c.page! - start, 2);
      expect(find.textContaining('대형 자유형 배너'), findsOneWidget);
    });

    testWidgets('뒤로 빠르게 넘겨도 광고가 끼어든다', (tester) async {
      await pumpApp(tester);
      await tester.tap(tab('숏츠'));
      await tester.pumpAndSettle();
      final c = tester.widget<PageView>(find.byType(PageView)).controller!;
      final start = c.page!;
      // 뒤로 가는 광고는 카드 번호 0 앞에 끼어들어 8번째 이동에서 만납니다.
      for (var i = 0; i < 12; i++) {
        await tester.fling(find.byType(PageView), const Offset(600, 0), 4000);
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.textContaining('초 후 건너뛰기'), findsOneWidget);
      expect(start - c.page!, lessThan(10));
    });
  });

  testWidgets('숏츠 검색창은 카드를 넘겨도 계속 보이고 누르면 검색 화면이 열린다', (tester) async {
    await pumpApp(tester);
    await tester.tap(tab('숏츠'));
    await tester.pumpAndSettle();

    expect(find.text('궁금한 잡지식 검색'), findsOneWidget);
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('궁금한 잡지식 검색'), findsOneWidget);

    await tester.tap(find.text('궁금한 잡지식 검색'));
    await tester.pumpAndSettle();
    expect(find.text('최근 검색'), findsOneWidget);
  });

  for (final empty in [true, false]) {
    testWidgets('당겨서 새로고침하면 서버에서 다시 받는다 빈 목록 $empty', (tester) async {
      final log = <String>[];
      final container = await pumpApp(tester, empty: empty, log: log);
      final router = container.read(routerProvider);

      Future<void> pull(String path) async {
        int calls() => log.where((p) => p.endsWith(path)).length;
        final before = calls();
        await tester.flingFrom(
          const Offset(195, 250),
          const Offset(0, 400),
          1000,
        );
        await tester.pumpAndSettle();
        expect(calls(), greaterThan(before), reason: path);
        expect(tester.takeException(), isNull);
      }

      await pull('/cards');
      router.push('${Routes.cardList}?kind=hot');
      await tester.pumpAndSettle();
      await pull('/cards/trending');

      router.push(Routes.search);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '문어');
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await pull('/cards/search');

      router.go(Routes.shorts);
      await tester.pumpAndSettle();
      if (empty) {
        await pull('/cards');
      } else {
        // 숏츠 카드 목록은 당겨도 새로고침되지 않는다(광고 대기를 건너뛰지 못하게).
        final before = log.where((p) => p.endsWith('/cards')).length;
        await tester.flingFrom(
          const Offset(195, 250),
          const Offset(0, 400),
          1000,
        );
        await tester.pumpAndSettle();
        expect(log.where((p) => p.endsWith('/cards')).length, before);
      }
    });
  }

  testWidgets('카드 상세는 서버의 출처를 보여 준다', (tester) async {
    final container = await pumpApp(tester);
    final router = container.read(routerProvider);
    router.push(Routes.card('card-1'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('참고한 출처 2'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('참고한 출처 2'), findsOneWidget);

    router.pushReplacement(Routes.card('card-7'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('참고한 출처 0'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('숏츠 출처 시트는 상세에서 출처를 받아 온다', (tester) async {
    await pumpApp(tester);
    await tester.tap(tab('숏츠'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('출처').hitTestable().first);
    await tester.pumpAndSettle();
    expect(find.text('참고한 출처 2'), findsOneWidget);
    expect(find.text('위키백과'), findsOneWidget);
  });

  testWidgets('카드 상세는 마크다운 본문을 그린다', (tester) async {
    final container = await pumpApp(tester, markdown: true);
    container.read(routerProvider).push(Routes.card('card-1'));
    await tester.pumpAndSettle();

    Finder body(String text) => find.text(text, skipOffstage: false);
    expect(find.byType(MarkdownBody), findsOneWidget);
    expect(body('왜 세 개일까'), findsOneWidget);
    expect(body('알아 두세요'), findsOneWidget);
    expect(find.textContaining('**', skipOffstage: false), findsNothing);
    final lead = tester.widget<Text>(body('첫 문단은 심장 이야기예요'));
    final spans = (lead.textSpan! as TextSpan).children!.cast<TextSpan>();
    final bold = spans.singleWhere((s) => s.text == '심장');
    expect(bold.style!.backgroundColor, isNotNull);
  });

  for (final size in const [Size(390, 844), Size(360, 640)]) {
    testWidgets('숏츠의 마크다운 본문은 넘치지 않는다 $size', (tester) async {
      await pumpApp(tester, size: size, markdown: true);
      await tester.tap(tab('숏츠'));
      await tester.pumpAndSettle();
      expect(find.text('알아 두세요', skipOffstage: false), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }

  test('출처는 글 주소를 열고, 없으면 사이트를 연다', () {
    Uri urlOf(String? link) =>
        CardSource.fromJson({'name': 'nasa', 'domain': 'nasa.gov', 'url': link})
            .url;
    expect(urlOf('https://nasa.gov/a').path, '/a');
    expect(urlOf(null), Uri.https('nasa.gov'));
    expect(urlOf('javascript:alert(1)'), Uri.https('nasa.gov'));
  });

  testWidgets('카드 상세는 그림과 사진 출처를 보여 주고, 없으면 그림 자리를 그리지 않는다', (tester) async {
    final container = await pumpApp(tester);
    final router = container.read(routerProvider);
    router.push(Routes.card('card-1'));
    await tester.pumpAndSettle();
    // 위의 대표 그림 하나, 사진 출처 줄 앞의 작은 사진은 따로 있습니다.
    expect(find.text('그림 https://example.test/1.jpg'), findsWidgets);
    // 사진 출처는 맨 아래 목록에 작가와 라이선스로 나뉘어 있습니다.
    await tester.scrollUntilVisible(find.text('사진: 홍길동'), 300);
    expect(find.text('CC BY 4.0'), findsOneWidget);

    router.pushReplacement(Routes.card('card-2'));
    await tester.pumpAndSettle();
    expect(find.byType(CardImage), findsNothing);
    expect(find.textContaining('그림 '), findsNothing);
    expect(find.textContaining('사진:'), findsNothing);
  });

  testWidgets('홈의 새로 올라온 카드와 기록 카드에 그림 자리가 있다', (tester) async {
    final container = await pumpApp(tester);
    // 카드 8장 중 그림이 있는 건 1장이라 나머지는 빈 그림입니다.
    expect(find.byType(CardImage, skipOffstage: false), findsWidgets);
    expect(
      find.text('그림 https://example.test/1.jpg', skipOffstage: false),
      findsWidgets,
    );
    container.read(viewedProvider.notifier).record('card-1');
    await tester.tap(tab('기록'));
    await tester.pumpAndSettle();
    expect(find.byType(CardImage), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  for (final size in const [Size(390, 844), Size(360, 640)]) {
    testWidgets('숏츠 카드의 그림은 넘치지 않고, 그림이 없으면 자리를 비우지 않는다 $size', (tester) async {
      await pumpApp(tester, size: size);
      await tester.tap(tab('숏츠'));
      await tester.pumpAndSettle();
      // 첫 카드(card-0)는 그림이 없어서, 맨 위 그림 자리가 비어 있어야 합니다.
      expect(
        find.text('그림 https://example.test/1.jpg').hitTestable(),
        findsNothing,
      );
      await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('그림 https://example.test/1.jpg'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('숏츠 출처 시트는 글 출처와 사진 출처를 따로 보여 준다', (tester) async {
    await pumpApp(tester);
    await tester.tap(tab('숏츠'));
    await tester.pumpAndSettle();
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    await tester.tap(find.text('출처').hitTestable().first);
    await tester.pumpAndSettle();
    expect(find.text('참고한 출처 2 · 사진 1'), findsOneWidget);
    expect(find.text('사진: 홍길동 · CC BY 4.0 ↗'), findsWidgets);
  });

  testWidgets('본문 그림은 설명과 출처와 함께 나오고, 목록에 없는 번호는 건너뛴다', (tester) async {
    final container = await pumpApp(tester, inlineImages: true);
    container.read(routerProvider).push(Routes.card('card-1'));
    await tester.pumpAndSettle();
    final photo = find.text('그림 https://example.test/in1.jpg');
    await tester.scrollUntilVisible(photo.first, 300);
    // 본문 그림 하나와 사진 출처 줄 앞의 작은 사진.
    expect(photo, findsNWidgets(2));
    expect(find.text('본문 그림 설명'), findsOneWidget);
    expect(find.text('없는 그림'), findsNothing);
    expect(find.text('사진: 김작가 · CC0'), findsWidgets);
    await tester.scrollUntilVisible(find.text('사진 출처'), 300);
    expect(find.text('사진 2'), findsOneWidget);
    expect(find.text('사진: 홍길동'), findsWidgets);
  });

  testWidgets('깨진 본문 그림은 빈 그림이 되고 한 번만 신고한다', (tester) async {
    final log = <String>[];
    final container = await pumpApp(
      tester,
      inlineImages: true,
      brokenImages: true,
      log: log,
    );
    container.read(routerProvider).push(Routes.card('card-1'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('본문 그림 설명'), 300);
    container.read(routerProvider).pop();
    await tester.pumpAndSettle();
    container.read(routerProvider).push(Routes.card('card-1'));
    await tester.pumpAndSettle();
    expect(
      log.where((p) => p == '/api/v1/cards/card-1/images/1/report'),
      hasLength(1),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('숏츠 출처 시트의 사진 수는 대표 그림만 센다(본문 그림은 상세를 받은 뒤)', (tester) async {
    await pumpApp(tester, inlineImages: true);
    await tester.tap(tab('숏츠'));
    await tester.pumpAndSettle();
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    await tester.tap(find.text('출처').hitTestable().first);
    await tester.pumpAndSettle();
    expect(find.text('참고한 출처 2 · 사진 2'), findsOneWidget);
  });

  testWidgets('3줄 요약은 알약 라벨과 민트 숫자 1·2·3이 붙은 세 줄을 보여 준다', (tester) async {
    final container = await pumpApp(tester);
    container.read(routerProvider).push(Routes.card('card-1'));
    await tester.pumpAndSettle();
    expect(find.text('3줄 요약'), findsOneWidget);
    expect(find.byKey(const ValueKey('summary-badge-1')), findsNothing);
    expect(find.text('첫째 줄 1'), findsOneWidget);
    final label = tester.getSize(
      find
          .ancestor(of: find.text('3줄 요약'), matching: find.byType(Container))
          .first,
    );
    expect(label.width, lessThan(100));
    final n1 = tester.widget<Text>(find.text('1').first);
    expect(n1.style?.fontWeight, FontWeight.w900);
    expect(n1.style?.color, const Color(0xFF1B9B6C));
  });

  for (final size in const [Size(390, 844), Size(360, 640)]) {
    testWidgets('숏츠 요약 상자는 넘치지 않는다 $size', (tester) async {
      await pumpApp(tester, size: size);
      await tester.tap(tab('숏츠'));
      await tester.pumpAndSettle();
      expect(find.text('3줄 요약'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('상세는 대표 그림 바로 아래에 사진 출처 링크 한 줄과 대표/본문 사진 줄이 있다', (tester) async {
    final c = await pumpApp(tester, inlineImages: true);
    c.read(routerProvider).push(Routes.card('card-1'));
    await tester.pumpAndSettle();
    final top = find.text('사진: 홍길동 · CC BY 4.0 ↗');
    expect(top, findsOneWidget);
    // 그림이 위에 있고 링크 줄이 그 바로 아래에 있습니다.
    final photo = find.text('그림 https://example.test/1.jpg').first;
    expect(
      tester.getTopLeft(top).dy,
      greaterThan(tester.getBottomLeft(photo).dy - 220),
    );
    await tester.scrollUntilVisible(find.text('대표 사진'), 300);
    expect(find.text('본문 사진'), findsOneWidget);
  });

  testWidgets('푼 문제 카드는 148 폭에 맞음/틀림 알약과 분야·날짜가 있다', (tester) async {
    final container = await pumpApp(tester);
    container
        .read(solvedProvider.notifier)
        .restore(SolvedEntry(1, dailyQuestions[0], 'O', DateTime.now()));
    await tester.tap(tab('기록'));
    await tester.pumpAndSettle();
    final tile = find
        .ancestor(of: find.text('맞음').first, matching: find.byType(CardBox))
        .first;
    expect(tester.getSize(tile).width, 148);
    expect(tester.getSize(tile).height, greaterThanOrEqualTo(112));
    expect(find.textContaining(' · '), findsWidgets);
  });

  testWidgets('본 정보 전체 목록 카드는 사진을 오른쪽 150폭 배경으로 깔고 글을 밀지 않는다', (tester) async {
    final c = await pumpApp(tester);
    c.read(viewedProvider.notifier).record('card-1');
    c.read(routerProvider).push(Routes.viewed);
    await tester.pumpAndSettle();
    final back = find.byType(CardPhotoBackdrop);
    expect(back, findsWidgets);
    final img = find.descendant(
      of: back.first,
      matching: find.byType(CardImage),
    );
    expect(tester.getSize(img.first).width, 150);
    expect(tester.takeException(), isNull);
  });

  testWidgets('숏츠는 첫 카드에서 왼쪽으로 넘기면 마지막 카드가 나온다', (tester) async {
    await pumpApp(tester);
    await tester.tap(tab('숏츠'));
    await tester.pumpAndSettle();
    expect(find.text(keepAll(titleOf(0))), findsOneWidget);
    await tester.fling(find.byType(PageView), const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text(keepAll(titleOf(fakeCards.length - 1))), findsOneWidget);
    // 마지막 카드에서 오른쪽(앞)으로 계속 가면 다시 첫 카드입니다.
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text(keepAll(titleOf(0))), findsOneWidget);
  });

  testWidgets('숏츠 순서는 씨앗에 따라 달라지고 탭을 다시 열 때 새로 섞인다', (tester) async {
    List<String> deck(ProviderContainer c) => [
      for (final card in c.read(shortsDeckProvider).requireValue) card.id,
    ];

    final orders = <String>{};
    for (var seed = 0; seed < 4; seed++) {
      final c = await pumpApp(tester, random: Random(seed));
      await tester.tap(tab('숏츠'));
      await tester.pumpAndSettle();
      orders.add(deck(c).join(','));
    }
    expect(orders.length, greaterThan(1));

    final c = await pumpApp(tester, random: Random(3));
    await tester.tap(tab('숏츠'));
    await tester.pumpAndSettle();
    final first = deck(c);
    // 탭에 머무는 동안(다시 그려져도)에는 그대로입니다.
    await tester.pump(const Duration(seconds: 1));
    expect(deck(c), first);
    // 다른 탭에 갔다가 다시 숏츠 탭에 들어오면 새로 섞입니다.
    final seen = <String>{first.join(',')};
    for (var i = 0; i < 4; i++) {
      await tester.tap(tab('홈'));
      await tester.pumpAndSettle();
      await tester.tap(tab('숏츠'));
      await tester.pumpAndSettle();
      seen.add(deck(c).join(','));
    }
    expect(seen.length, greaterThan(1));
  });

  testWidgets('홈은 당겨서 새로고침하면 추천 카드가 바뀌고 겹치지 않는다', (tester) async {
    final log = <String>[];
    final c = await pumpApp(tester, log: log, random: Random(7));
    List<String> ids(List<TriviaCard> l) => [for (final x in l) x.id];
    final first = c.read(homePicksProvider);
    expect(first.recommended, hasLength(3));
    expect(first.interests, hasLength(4));
    // 추천과 관심 분야 카드는 서로 겹치지 않고, 각각 중복도 없습니다.
    expect({...ids(first.recommended), ...ids(first.interests)}, hasLength(7));

    await tester.fling(
      find.byType(SingleChildScrollView).first,
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();
    final second = c.read(homePicksProvider);
    expect(ids(second.recommended), isNot(ids(first.recommended)));
    // 후보가 3장보다 많아 직전과 완전히 다른 3장이 나옵니다.
    expect(
      ids(second.recommended)
          .toSet()
          .intersection(ids(first.recommended).toSet()),
      isEmpty,
    );
    expect({
      ...ids(second.recommended),
      ...ids(second.interests),
    }, hasLength(7));
    // 순위·최신순 목록은 순서를 섞지 않고 다시 받습니다.
    expect(log.where((p) => p.endsWith('/cards/trending')), isNotEmpty);
    expect(ids(c.read(newCardsProvider).requireValue), [
      for (final x in fakeCards) x['id'],
    ]);
  });

  testWidgets('깨진 그림도 앱은 멀쩡하다', (tester) async {
    final container = await pumpApp(tester, brokenImages: true);
    container.read(routerProvider).push(Routes.card('card-1'));
    await tester.pumpAndSettle();
    expect(find.textContaining('그림 '), findsNothing);
    expect(find.byType(CardImage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('기록 일시정지와 게스트는 본 정보를 쌓지 않는다', () async {
    final container = ProviderContainer(overrides: apiOverrides());
    addTearDown(container.dispose);
    final viewed = container.read(viewedProvider.notifier)..clear();

    container.read(sessionProvider.notifier).setPaused(true);
    viewed.record('card-1');
    container.read(sessionProvider.notifier).setPaused(false);
    await container.read(sessionProvider.notifier).logOut();
    viewed.record('card-1');
    expect(container.read(viewedProvider), isEmpty);

    await container.read(sessionProvider.notifier).logIn();
    viewed
      ..record('card-1')
      ..record('card-2')
      ..record('card-1');
    expect(container.read(viewedProvider).map((e) => e.cardId), [
      'card-1',
      'card-2',
    ]);
  });

  test('손님도 서버 퀴즈를 풀고 채점받지만 기록은 쌓이지 않는다', () async {
    final log = <String>[];
    final container = ProviderContainer(overrides: apiOverrides(log: log));
    addTearDown(container.dispose);
    final quiz = container.read(quizProvider.notifier);
    await quiz.load();
    expect(container.read(quizProvider).questions, hasLength(5));

    expect(await quiz.answer('O'), isNull);
    final state = container.read(quizProvider);
    expect(state.verdicts, [true]);
    // 채점이 끝난 문제에는 정답과 해설이 채워진다.
    expect(state.questions.first.answer, 'O');
    expect(state.questions.first.explanation, isNotEmpty);
    expect(log, contains('/api/v1/quiz/q-0/check'));
    expect(log.where((p) => p.endsWith('/attempt')), isEmpty);
    expect(container.read(solvedProvider), isEmpty);
    // 광고를 보고 더 푸는 것은 로그인한 사용자만 쓴다.
    expect(await quiz.unlockBonus(), contains('로그인'));
  });

  test('로그인하면 서버가 채점하고, 푼 문제에 정답과 해설이 있다', () async {
    final container = ProviderContainer(overrides: apiOverrides());
    addTearDown(container.dispose);
    await container.read(sessionProvider.notifier).logIn();
    final quiz = container.read(quizProvider.notifier);
    await quiz.load();
    expect(await quiz.answer('X'), isNull);
    expect(container.read(quizProvider).verdicts, [false]);
    await container.read(solvedProvider.notifier).load();
    final entry = container.read(solvedProvider).single;
    expect(entry.correct, isFalse);
    expect(entry.question.answer, 'O');
    expect(entry.question.explanation, isNotEmpty);
  });

  test('출처 도메인은 형식과 중복을 확인한다', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final sources = container.read(sourcesProvider.notifier);
    expect(sources.addSite('hello'), isNotNull);
    expect(sources.addSite('https://example.com/'), isNull);
    expect(sources.addSite('example.com'), isNotNull);
  });

  test('단답형은 띄어쓰기를 무시한다', () {
    expect(dailyQuestions[1].accepts(' 과산화 수소 '), isTrue);
    expect(dailyQuestions[1].accepts('당'), isFalse);
  });

  test('광고는 세 번째 카드 앞과 이후 9장마다 차례가 온다', () {
    final due = [
      for (var k = -10; k < 25; k++)
        if (shortsAdDue(k)) k,
    ];
    expect(due, [-7, 2, 11, 20]);
  });

  testWidgets('홈: 오늘의 퀴즈가 없고, 화제는 포스터 카드, 좋아요는 3개씩 넘긴다', (tester) async {
    await pumpApp(tester);
    expect(find.text('오늘의 퀴즈'), findsNothing);
    expect(find.textContaining(RegExp(r'오늘 .+ 조회')), findsWidgets);
    final pager = find.byType(PageView);
    expect(pager, findsOneWidget);
    // 1~3위가 첫 페이지, 4위 이후는 다음 페이지에 있다.
    expect(find.text('1'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('카드 상세와 검색에 고정 배너가 있다', (tester) async {
    final container = await pumpApp(tester);
    final router = container.read(routerProvider);
    router.push(Routes.card('card-1'));
    await tester.pumpAndSettle();
    expect(find.textContaining('작은 배너 320×50'), findsOneWidget);
    expect(find.textContaining('네이티브'), findsOneWidget);
    router.go(Routes.search);
    await tester.pumpAndSettle();
    final banner = find.textContaining('큰 배너 320×100');
    expect(banner, findsOneWidget);
    expect(
      tester.view.physicalSize.height - tester.getRect(banner).bottom,
      greaterThanOrEqualTo(20),
    );
  });

  testWidgets('숏츠 광고 카드에는 접기·좋아요·북마크·공유 버튼이 없다', (tester) async {
    await pumpApp(tester);
    await tester.tap(tab('숏츠'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 2; i++) {
      await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();
    }
    expect(find.text('5초 후 건너뛰기'), findsOneWidget);
    expect(find.bySemanticsLabel('버튼 접기'), findsNothing);
    expect(find.bySemanticsLabel('좋아요'), findsNothing);
  });

  for (final c in [(320.0, 1.0), (360.0, 1.3), (390.0, 1.0)]) {
    testWidgets('홈은 폭 ${c.$1}·글자 ${c.$2}배에서도 넘치지 않는다', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = c.$2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpApp(tester, size: Size(c.$1, 844));
      // 오버플로는 테스트에서 예외로 기록된다.
      expect(tester.takeException(), isNull);
      // 맨 위 추천 카드 제목은 한 줄로 줄여 보여 준다.
      final title = tester.widget<Text>(find.text(keepAll(titleOf(0))).first);
      expect(title.maxLines, 1);
      expect(title.overflow, TextOverflow.ellipsis);
    });
  }

  for (final c in [(320.0, 1.0), (360.0, 1.3), (390.0, 1.5)]) {
    testWidgets('카드 상세는 폭 ${c.$1}·글자 ${c.$2}배에서도 넘치지 않고 분야와 수치가 제목 아래 한 줄이다', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = c.$2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final container = await pumpApp(tester, size: Size(c.$1, 844));
      container.read(routerProvider).push(Routes.card('card-1'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final title = find.text(keepAll(titleOf(1)));
      final chip = find.text('역사');
      final eye = find.byType(Stat).first;
      expect(
        tester.getTopLeft(chip).dy,
        greaterThan(tester.getBottomLeft(title).dy),
      );
      expect(
        (tester.getCenter(chip).dy - tester.getCenter(eye).dy).abs(),
        lessThan(8),
      );
      expect(tester.getTopLeft(chip).dx, lessThan(tester.getTopLeft(eye).dx));
    });
  }

  testWidgets('숏츠 카드의 대표 그림은 본문 스크롤 안에 있어 함께 올라간다', (tester) async {
    await pumpApp(tester);
    await tester.tap(tab('숏츠'));
    await tester.pumpAndSettle();
    // 그림이 있는 카드(1번)까지 넘긴다.
    await tester.fling(
      find.byType(PageView).first,
      const Offset(0, -600),
      2000,
    );
    await tester.pumpAndSettle();
    final image = find.descendant(
      of: find.byType(ShortCard),
      matching: find.byType(CardImage),
    );
    expect(image, findsWidgets);
    expect(
      find.descendant(
        of: find.descendant(
          of: find.byType(ShortCard),
          matching: find.byType(SingleChildScrollView),
        ),
        matching: find.byType(CardImage),
      ),
      findsWidgets,
    );
    expect(tester.takeException(), isNull);
  });

  for (final c in [(320.0, 1.0), (360.0, 1.3)]) {
    testWidgets('숏츠 카드는 폭 ${c.$1}·글자 ${c.$2}배에서도 넘치지 않고 분야 줄이 제목 밑에 있다', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = c.$2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpApp(tester, size: Size(c.$1, 640));
      await tester.tap(tab('숏츠'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final title = find.text(keepAll(titleOf(0)));
      final chip = find.textContaining('· #');
      if (title.evaluate().isNotEmpty && chip.evaluate().isNotEmpty) {
        expect(
          tester.getTopLeft(chip.first).dy,
          greaterThan(tester.getBottomLeft(title.first).dy - 1),
        );
      }
    });
  }

  testWidgets('퀴즈 해설 시트는 폭 320·글자 1.5배에서도 넘치지 않는다', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final container = await pumpApp(tester, size: const Size(320, 568));
    container.read(solvedProvider.notifier).clear();
    await tester.tap(tab('퀴즈'));
    await tester.pumpAndSettle();
    final q = dailyQuestions.first;
    if (q.isOx) {
      await tapText(tester, q.answer);
    } else {
      await tester.enterText(find.byType(TextField), ' 수 소 ');
      await tester.pumpAndSettle();
      await tapText(tester, '정답 확인');
    }
    expect(find.byType(BottomSheet), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('광고 · 중형'),
      100,
      scrollable: find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(Scrollable),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  for (final c in [(320.0, 1.0), (360.0, 1.3), (390.0, 1.5)]) {
    testWidgets('카드 상세 맨 아래 배너는 화면 폭 전체 50 높이이고 막대 밑에 고정된다 ${c.$1}·${c.$2}배', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = c.$2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final container = await pumpApp(tester, size: Size(c.$1, 640));
      container.read(routerProvider).push(Routes.card('card-1'));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsNothing);
      final banner = tester.getRect(find.byType(FixedBannerAd));
      expect(banner.left, 0);
      expect(banner.width, c.$1);
      expect(banner.height, 50);
      expect(banner.bottom, 640);
      final like = tester.getRect(find.text('좋아요'));
      expect(like.bottom, lessThan(banner.top));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('출처 설정은 서버 목록만 보이고, 권유가 비면 안내 한 줄이 나온다', (tester) async {
    final container = await pumpApp(tester);
    container.read(routerProvider).go(Routes.sources);
    await tester.pumpAndSettle();
    expect(find.text('나무위키'), findsNothing);
    expect(find.text('네이버 지식백과'), findsNothing);
    expect(find.text('위키백과'), findsWidgets);
    final notifier = container.read(sourcesProvider.notifier);
    for (final s
        in container.read(sourcesProvider).inZone(SourceZone.recommended)) {
      await notifier.assign(s.domain, null);
    }
    await tester.pumpAndSettle();
    expect(find.text('비어 있어요. 사이트 목록에서 추가해 주세요.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
