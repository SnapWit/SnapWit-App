import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snapwit/shared/load_failed.dart';
import 'package:snapwit/shared/widgets.dart';

void main() {
  testWidgets('빈 상태는 가운데에 있고 당겨서 새로고침된다', (tester) async {
    var refreshed = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CenteredState(
            onRefresh: () async => refreshed++,
            child: const EmptyNote('아직 카드가 없어요'),
          ),
        ),
      ),
    );

    final screen = tester.getCenter(find.byType(Scaffold));
    final note = tester.getCenter(find.text('아직 카드가 없어요'));
    expect(note.dx, closeTo(screen.dx, 1));
    expect(note.dy, closeTo(screen.dy, 1));

    await tester.fling(find.text('아직 카드가 없어요'), const Offset(0, 300), 1000);
    await tester.pumpAndSettle();
    expect(refreshed, 1);
  });
}
