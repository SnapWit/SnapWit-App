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
      padding: const EdgeInsets.only(top: 12, bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Inset(
            child: CardBox(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  const AppIcon(AppIcons.clock, color: AppColors.secondary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '기록 일시정지',
                          style: ts(13.5, weight: FontWeight.w500),
                        ),
                        Text(
                          '켜면 본 정보와 푼 문제가 기록에 쌓이지 않아요',
                          style: ts(11.5, color: AppColors.secondary),
                        ),
                      ],
                    ),
                  ),
                  // 스위치의 위아래 터치 여백은 카드 높이에 더하지 않습니다.
                  SizedBox(
                    width: 44,
                    height: 26,
                    child: OverflowBox(
                      maxWidth: 44,
                      maxHeight: 40,
                      child: ToggleSwitch(
                        label: '기록 일시정지',
                        value: session.paused,
                        onChanged: (v) => changePaused(context, ref, v),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppDimens.historyZoneGap),
          Inset(
            child: _StudyCard(viewed: viewed, solved: solved),
          ),
          const SizedBox(height: AppDimens.historyZoneGap),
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
    const line = Color(0xFFE3EAEC);
    return CardBox(
      radius: 14,
      padding: const EdgeInsets.all(14),
      // 캔버스 .lrn: 0 1px 2px .08, 0 4px 14px .12 (다른 카드는 .07)
      shadow: const [
        BoxShadow(
          color: Color(0x1412343B),
          offset: Offset(0, 1),
          blurRadius: 2,
        ),
        BoxShadow(
          color: Color(0x1F12343B),
          offset: Offset(0, 4),
          blurRadius: 14,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text('학습 기록', style: ts(14, weight: FontWeight.w900)),
              const Spacer(),
              const AppIcon(
                AppIcons.flameF,
                size: 16,
                color: Color(0xFFFF7A3D),
              ),
              const SizedBox(width: 3),
              Text(
                '연속 $streak일',
                style: ts(
                  12,
                  weight: FontWeight.w700,
                  color: AppColors.bookmark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Padding(
            // 오늘 표시의 바깥 링(4)이 카드 안쪽 여백 안에 들어오게 합니다.
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var i = 0; i < 7; i++)
                  Column(
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: active.contains(monday.add(Duration(days: i)))
                              ? AppColors.mint
                              : AppColors.soft,
                          // 오늘: 흰 2px + 민트 4px 링.
                          boxShadow: monday.add(Duration(days: i)) == today
                              ? const [
                                  BoxShadow(
                                    color: AppColors.mint,
                                    spreadRadius: 4,
                                  ),
                                  BoxShadow(
                                    color: Colors.white,
                                    spreadRadius: 2,
                                  ),
                                ]
                              : null,
                        ),
                        child: active.contains(monday.add(Duration(days: i)))
                            ? const AppIcon(
                                AppIcons.check,
                                size: 14,
                                color: Colors.white,
                              )
                            : null,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        names[i],
                        style: ts(10.5, color: AppColors.secondary),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: line),
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  _Stat('이번 주 본 카드', '$weekViewed'),
                  const VerticalDivider(width: 1, color: line),
                  _Stat('푼 문제', '${weekSolved.length}'),
                  const VerticalDivider(width: 1, color: line),
                  _Stat('정답률', rate),
                ],
              ),
            ),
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
        Text(
          value,
          style: ts(18, weight: FontWeight.w800, color: AppColors.mintDark),
        ),
        const SizedBox(height: 2),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 맨 위 가로 꽉 찬 사진 170×72. 사진이 없으면 회색 자리를 둡니다.
          SizedBox(
            height: 72,
            child: card.imageUrl == null
                ? const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFEEF3F3), Color(0xFFE3EAEC)],
                      ),
                    ),
                    child: Center(
                      child: AppIcon(
                        AppIcons.cards,
                        size: 24,
                        color: AppColors.dashed,
                      ),
                    ),
                  )
                : CardImage(card, height: 72, borderRadius: BorderRadius.zero),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 11),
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
                      style: ts(11.5, color: AppColors.secondary, height: 1.55),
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
          onTap: () => context.push(Routes.group(id)),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  if (liked) ...[
                    const AppIcon(
                      AppIcons.heartF,
                      size: 15,
                      color: AppColors.like,
                    ),
                    const SizedBox(width: 5),
                  ],
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ts(
                        13,
                        weight: FontWeight.w700,
                        color: liked ? AppColors.likeText : AppColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
              Text('카드 $count개', style: ts(11, color: AppColors.secondary)),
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
  const ResultPill(this.correct, {super.key, this.tall = false});

  final bool correct;

  /// 푼 문제 화면 값(높이 24, 모서리 12). 기본은 알약 22.
  final bool tall;

  @override
  Widget build(BuildContext context) {
    final color = correct ? AppColors.correct : AppColors.wrong;
    return Container(
      height: tall ? 24 : 22,
      padding: tall
          ? const EdgeInsets.fromLTRB(7, 0, 10, 0)
          : const EdgeInsets.fromLTRB(6, 0, 8, 0),
      decoration: BoxDecoration(
        color: correct
            ? AppColors.correctBackground
            : AppColors.wrongBackground,
        borderRadius: BorderRadius.circular(tall ? 12 : 999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(
            correct ? AppIcons.check : AppIcons.x,
            size: 13,
            color: color,
          ),
          const SizedBox(width: 3),
          Text(
            correct ? '맞음' : '틀림',
            style: ts(11, weight: FontWeight.w700, color: color),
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
