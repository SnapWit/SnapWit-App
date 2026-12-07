import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models.dart';
import '../../data/card_registry.dart';
import '../../shared/card_actions.dart';
import '../../shared/load_failed.dart';
import '../../shared/sheets.dart';
import '../../shared/widgets.dart';
import '../../state/app_state.dart';
import 'date_header.dart';
import 'guest_record.dart';
import 'history_screen.dart';
import 'stacked_cards.dart';

class ViewedScreen extends ConsumerWidget {
  const ViewedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final entries = ref.watch(viewedProvider);
    final days = <String, List<ViewedEntry>>{};
    for (final e in entries) {
      days.putIfAbsent(dayLabel(e.at), () => []).add(e);
    }

    Future<void> clear() async {
      final viewed = ref.read(viewedProvider.notifier);
      final ok = await confirmSheet(
        context,
        title: '본 정보를 모두 지울까요?',
        message: '지운 기록은 되돌릴 수 없어요.',
        confirm: '전체 삭제',
        danger: true,
      );
      if (ok) viewed.clear();
    }

    void remove(ViewedEntry entry) {
      final viewed = ref.read(viewedProvider.notifier)..remove(entry);
      showUndo(context, '기록을 삭제했어요', () => viewed.restore(entry));
    }

    return Scaffold(
      appBar: SubBar(
        title: '내가 본 정보',
        actions: [
          if (session.loggedIn)
            MoreMenu(
              actions: [
                MenuAction(
                  session.paused ? '기록 다시 시작' : '기록 일시정지',
                  () => changePaused(context, ref, !session.paused),
                  icon: AppIcons.clock,
                ),
                MenuAction('전체 삭제', clear, icon: AppIcons.trash, danger: true),
              ],
            ),
        ],
      ),
      body: !session.loggedIn
          ? const GuestRecord()
          : entries.isEmpty
          ? const CenteredState(
              child: EmptyNote('아직 본 정보가 없어요', icon: AppIcons.clock),
            )
          : CustomScrollView(
              slivers: [
                for (final day in days.entries)
                  SliverMainAxisGroup(
                    slivers: [
                      PinnedHeaderSliver(
                        child: DateHeader(day.key, day.value.length),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(14, 2, 14, 16),
                        sliver: SliverToBoxAdapter(
                          child: StackedCards(
                            children: [
                              for (final e in day.value)
                                StackCard(
                                  key: ValueKey(e.cardId),
                                  card: cardById(e.cardId),
                                  time: clockLabel(e.at),
                                  actions: [
                                    MenuAction(
                                      '공유',
                                      () => shareCard(cardById(e.cardId)),
                                      icon: AppIcons.share,
                                    ),
                                    MenuAction(
                                      '기록 삭제',
                                      () => remove(e),
                                      icon: AppIcons.trash,
                                      danger: true,
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
    );
  }
}
