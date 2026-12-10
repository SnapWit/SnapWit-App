import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../data/card_registry.dart';
import '../../shared/card_actions.dart';
import '../../shared/sheets.dart';
import '../../shared/widgets.dart';
import '../../state/app_state.dart';
import 'guest_record.dart';
import 'stacked_cards.dart';

/// 그룹 하나의 카드. 좋아요는 지우거나 이름을 바꿀 수 없습니다.
class GroupScreen extends ConsumerWidget {
  const GroupScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loggedIn = ref.watch(sessionProvider).loggedIn;
    final library = ref.watch(libraryProvider);
    final liked = groupId == Routes.likedGroup;
    final group = liked
        ? null
        : library.groups.where((g) => '${g.id}' == groupId).firstOrNull;
    final name = liked ? '좋아요' : group?.name ?? '그룹';
    final ids = liked ? library.liked : group?.cardIds ?? const <String>[];

    Future<void> rename() async {
      final notifier = ref.read(libraryProvider.notifier);
      final next = await nameSheet(
        context,
        title: '이름 바꾸기',
        confirm: '저장',
        initial: name,
      );
      if (next != null) notifier.renameGroup(group!.id, next);
    }

    Future<void> delete() async {
      final notifier = ref.read(libraryProvider.notifier);
      final ok = await confirmSheet(
        context,
        title: '그룹을 삭제할까요?',
        message: '그룹만 지워지고 카드는 남아 있어요.',
        confirm: '삭제',
        danger: true,
      );
      if (!ok || !context.mounted) return;
      context.pop();
      notifier.deleteGroup(group!.id);
    }

    return Scaffold(
      appBar: SubBar(
        title: name,
        actions: [
          if (loggedIn && group != null)
            MoreMenu(
              actions: [
                MenuAction('이름 바꾸기', rename),
                MenuAction('그룹 삭제', delete, icon: AppIcons.trash, danger: true),
              ],
            ),
        ],
      ),
      body: !loggedIn
          ? const GuestRecord()
          : ListView(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
              children: [
                Text(
                  '카드 ${ids.length}개',
                  style: ts(
                    12.5,
                    weight: FontWeight.w700,
                    color: AppColors.secondary,
                  ),
                ),
                const SizedBox(height: 10),
                if (ids.isEmpty)
                  const EmptyNote(
                    '담은 카드가 없어요',
                    message: '카드에서 좋아요나 북마크를 눌러 보세요.',
                    icon: AppIcons.bm,
                  )
                else
                  StackedCards(
                    children: [
                      for (final id in ids.reversed)
                        StackCard(
                          key: ValueKey(id),
                          card: cardById(id),
                          actions: [
                            MenuAction(
                              '공유',
                              () => shareCard(cardById(id)),
                              icon: AppIcons.share,
                            ),
                            MenuAction(
                              liked ? '좋아요 취소' : '그룹에서 빼기',
                              () {
                                final n = ref.read(libraryProvider.notifier);
                                liked
                                    ? n.toggleLike(id)
                                    : n.removeFromGroup(group!.id, id);
                              },
                              icon: liked ? AppIcons.heart : AppIcons.x,
                              danger: true,
                            ),
                          ],
                        ),
                    ],
                  ),
              ],
            ),
    );
  }
}
