import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../data/models.dart';
import '../../data/card_registry.dart';
import '../../shared/card_actions.dart';
import '../../shared/card_image.dart';
import '../../shared/sheets.dart';
import '../../shared/widgets.dart';
import '../../state/app_state.dart';
import 'guest_record.dart';

/// 일시정지를 켤 때는 먼저 확인합니다.
Future<void> changePaused(
  BuildContext context,
  WidgetRef ref,
  bool paused,
) async {
  final session = ref.read(sessionProvider.notifier);
  if (paused) {
    final ok = await confirmSheet(
      context,
      title: '기록을 일시정지할까요?',
      message: '켜면 본 정보와 푼 문제가 기록에 쌓이지 않아요.',
      confirm: '일시정지',
    );
    if (!ok) return;
  }
  if (!await session.setPaused(paused) && context.mounted) {
    showToast(context, '서버에 저장하지 못했어요');
  }
}

Future<void> createGroup(BuildContext context, WidgetRef ref) async {
  final library = ref.read(libraryProvider.notifier);
  final name = await nameSheet(context, title: '새 그룹', confirm: '만들기');
  if (name != null) library.addGroup(name);
}

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: const Text('기록'),
        titleTextStyle: barTitleStyle(),
      ),
      body: session.loggedIn
          ? _body(context, ref, session)
          : const GuestRecord(),
    );
  }

  Widget _body(BuildContext context, WidgetRef ref, Session session) {
    final viewed = ref.watch(viewedProvider);
    final library = ref.watch(libraryProvider);
    final solved = ref.watch(solvedProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.only(top: 12, bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Inset(
            child: CardBox(
              child: ListRow(
                title: '기록 일시정지',
                subtitle: '켜면 본 정보와 푼 문제가 기록에 쌓이지 않아요',
                trailing: ToggleSwitch(
                  label: '기록 일시정지',
                  value: session.paused,
                  onChanged: (v) => changePaused(context, ref, v),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Inset(
            child: _StudyCard(viewed: viewed, solved: solved),
          ),
          const SizedBox(height: 12),
          const Inset(child: AdSlot.banner()),
          const SizedBox(height: AppDimens.historyZoneGap),
          Inset(
            child: SectionHeader(
              gap: AppDimens.historyTitleToContent,
              '내가 본 정보',
              action: '전체 보기',
              onAction: () => context.push(Routes.viewed),
            ),
          ),
          if (viewed.isEmpty)
            const _Nothing('아직 본 정보가 없어요')
          else
            HorizontalStrip(
              children: [for (final e in viewed.take(8)) _ViewedCard(e)],
            ),
          const SizedBox(height: AppDimens.historyZoneGap),
          Inset(
            child: SectionHeader(
              gap: AppDimens.historyTitleToContent,
              '그룹',
              action: '+ 새 그룹',
              actionIcon: null,
              onAction: () => createGroup(context, ref),
            ),
          ),
          HorizontalStrip(
            children: [
              _GroupTile(
                id: Routes.likedGroup,
                name: '좋아요',
                count: library.liked.length,
                liked: true,
              ),
              for (final g in library.groups)
                _GroupTile(
                  id: '${g.id}',
                  name: g.name,
                  count: g.cardIds.length,
                ),
              _NewGroupTile(onTap: () => createGroup(context, ref)),
            ],
          ),
          const SizedBox(height: AppDimens.historyZoneGap),
          Inset(
            child: SectionHeader(
              gap: AppDimens.historyTitleToContent,
              '푼 문제',
              action: '전체 보기',
              onAction: () => context.push(Routes.solved),
            ),
          ),
          if (solved.isEmpty)
            const _Nothing('아직 푼 문제가 없어요')
          else
            HorizontalStrip(
              children: [for (final e in solved.take(8)) _SolvedTile(e)],
            ),
        ],
      ),
    );
  }
}

class _Nothing extends StatelessWidget {
  const _Nothing(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 2, 14, 8),
    child: CardBox(
      padding: const EdgeInsets.all(18),
      child: Center(
        child: Text(text, style: ts(12, color: AppColors.secondary)),
      ),
    ),
  );
}

/// 학습 기록 카드: 연속 일수, 월~일 점, 이번 주 본 카드/푼 문제/정답률.
/// 서버에 통계가 없어 앱이 가진 본 정보·푼 문제 기록으로 계산합니다.
class _StudyCard extends StatelessWidget {
  const _StudyCard({required this.viewed, required this.solved});

  final List<ViewedEntry> viewed;
  final List<SolvedEntry> solved;

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  Widget build(BuildContext context) {
    final today = _day(DateTime.now());
    final active = {
      for (final e in viewed) _day(e.at),
      for (final e in solved) _day(e.at),
    };
    var streak = 0;
    for (var d = today; ; d = d.subtract(const Duration(days: 1))) {
      if (!active.contains(d)) {
        if (d == today) continue; // 오늘 아직 안 했으면 어제부터 셉니다.
        break;
      }
      streak++;
    }
    final monday = today.subtract(Duration(days: today.weekday - 1));
    bool inWeek(DateTime at) => !_day(at).isBefore(monday);
    final weekViewed = viewed.where((e) => inWeek(e.at)).length;
    final weekSolved = solved.where((e) => inWeek(e.at)).toList();
    final correct = weekSolved.where((e) => e.correct).length;
    final rate = weekSolved.isEmpty
        ? '-'
        : '${(correct * 100 / weekSolved.length).round()}%';
    const names = ['월', '화', '수', '목', '금', '토', '일'];
    return CardBox(
      radius: 14,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AppIcon(
                AppIcons.flameF,
                size: 22,
                color: Color(0xFFFF7A3D),
              ),
              const SizedBox(width: 6),
              Text('$streak일 연속', style: ts(16, weight: FontWeight.w800)),
              const Spacer(),
              Text('학습 기록', style: ts(11, color: AppColors.secondary)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < 7; i++)
                Column(
                  children: [
                    Text(names[i], style: ts(10, color: AppColors.secondary)),
                    const SizedBox(height: 4),
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: active.contains(monday.add(Duration(days: i)))
                            ? AppColors.mint
                            : AppColors.soft,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _Stat('본 카드', '$weekViewed'),
              _Stat('푼 문제', '${weekSolved.length}'),
              _Stat('정답률', rate),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Text(value, style: ts(15, weight: FontWeight.w800)),
        Text(label, style: ts(10.5, color: AppColors.secondary)),
      ],
    ),
  );
}

class _ViewedCard extends StatelessWidget {
  const _ViewedCard(this.entry);

  final ViewedEntry entry;

  @override
  Widget build(BuildContext context) {
    final card = cardById(entry.cardId);
    return CardBox(
      width: 172,
      height: 212,
      onTap: () => openCard(context, card.id),
      child: CardPhotoBackdrop(
        card: card,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      keepAll(card.title),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: ts(
                        14,
                        weight: FontWeight.w700,
                        height: 1.4,
                        spacing: -0.14,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: Text(
                        keepAll(card.preview),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: ts(
                          11.5,
                          color: AppColors.secondary,
                          height: 1.55,
                        ),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Pill(card.category),
                        Text(
                          agoLabel(entry.at),
                          style: ts(10, color: AppColors.secondary),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupTile extends StatelessWidget {
  const _GroupTile({
    required this.id,
    required this.name,
    required this.count,
    this.liked = false,
  });

  final String id;
  final String name;
  final int count;
  final bool liked;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: Align(
        alignment: Alignment.topCenter,
        child: CardBox(
          width: 112,
          height: 88,
          color: liked ? AppColors.likeBackground : AppColors.card,
          borderColor: liked ? AppColors.likeLine : AppColors.line,
          // 겹쳐 쌓인 모양.
          shadow: const [
            BoxShadow(color: AppColors.line, offset: Offset(4, 4)),
            BoxShadow(color: Colors.white, offset: Offset(3, 3)),
          ].reversed.toList(),
          onTap: () => context.push(Routes.group(id)),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AppIcon(
                liked ? AppIcons.heartF : AppIcons.bmF,
                size: liked ? 17 : 20,
                color: liked ? AppColors.like : AppColors.bookmark,
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(
                      13,
                      weight: FontWeight.w700,
                      color: liked ? AppColors.likeText : AppColors.ink,
                    ),
                  ),
                  Text('$count개', style: ts(11, color: AppColors.secondary)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NewGroupTile extends StatelessWidget {
  const _NewGroupTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: SizedBox(
        width: 112,
        height: 88,
        child: DashedBox(
          color: AppColors.dashed,
          child: InkWell(
            onTap: onTap,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const AppIcon(
                  AppIcons.plus,
                  size: 20,
                  color: AppColors.secondary,
                ),
                const SizedBox(height: 2),
                Text('새 그룹', style: ts(12, color: AppColors.secondary)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SolvedTile extends StatelessWidget {
  const _SolvedTile(this.entry);

  final SolvedEntry entry;

  @override
  Widget build(BuildContext context) {
    final cardId = entry.question.cardId;
    final category = cardId == null ? '퀴즈' : cardById(cardId).category;
    return CardBox(
      width: 148,
      radius: 14,
      constraints: const BoxConstraints(minHeight: 112),
      onTap: () => context.push(Routes.solved),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ResultPill(entry.correct),
          const SizedBox(height: 8),
          Text(
            entry.question.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: ts(13, weight: FontWeight.w700, height: 1.4),
          ),
          const SizedBox(height: 8),
          Text(
            '$category · ${dayLabel(entry.at)}',
            style: ts(10.5, color: AppColors.secondary),
          ),
        ],
      ),
    );
  }
}

/// 푼 문제 카드 위의 맞음/틀림 알약(높이 22, 연한 초록 / 연한 빨강).
class ResultPill extends StatelessWidget {
  const ResultPill(this.correct, {super.key});

  final bool correct;

  @override
  Widget build(BuildContext context) {
    final color = correct ? AppColors.correct : AppColors.wrong;
    return Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: correct
            ? AppColors.correctBackground
            : AppColors.wrongBackground,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(
            correct ? AppIcons.check : AppIcons.x,
            size: 12,
            color: color,
          ),
          const SizedBox(width: 3),
          Text(
            correct ? '맞음' : '틀림',
            style: ts(10.5, weight: FontWeight.w700, color: color),
          ),
        ],
      ),
    );
  }
}

/// 맞음 / 틀림 표시.
class ResultMark extends StatelessWidget {
  const ResultMark(this.correct, {super.key});

  final bool correct;

  @override
  Widget build(BuildContext context) {
    final color = correct ? AppColors.correct : AppColors.wrong;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppIcon(correct ? AppIcons.check : AppIcons.x, size: 13, color: color),
        const SizedBox(width: 3),
        Text(
          correct ? '맞음' : '틀림',
          style: ts(11, weight: FontWeight.w700, color: color),
        ),
      ],
    );
  }
}
