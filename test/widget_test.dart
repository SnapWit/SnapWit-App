import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snapwit/app/app.dart';
import 'package:snapwit/theme/app_theme.dart';

void main() {
  testWidgets('하단 탭 4개로 이동할 수 있다', (tester) async {
    // 테스트에서는 글꼴을 내려받지 않습니다.
    await tester.pumpWidget(
      ProviderScope(child: SnapWitApp(theme: AppTheme.build())),
    );
    await tester.pumpAndSettle();

    Finder appBarTitle(String text) => find.descendant(
      of: find.byType(AppBar),
      matching: find.text(text, findRichText: true),
    );
    Finder tab(String label) => find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(label),
    );

    expect(appBarTitle('SnapWit'), findsOneWidget);
    for (final label in ['숏츠', '기록', '설정']) {
      await tester.tap(tab(label));
      await tester.pumpAndSettle();
      expect(appBarTitle(label), findsOneWidget);
    }
    await tester.tap(tab('홈'));
    await tester.pumpAndSettle();
    expect(appBarTitle('SnapWit'), findsOneWidget);
    expect(tester.getSize(find.byType(NavigationBar)).height, 56);
  });
}
