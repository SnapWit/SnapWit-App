import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../data/models.dart';
import '../../data/sample_data.dart';
import '../../shared/app_logo.dart';
import '../../shared/card_actions.dart';
import '../../shared/card_image.dart';
import '../../shared/load_failed.dart';
import '../../shared/widgets.dart';
import '../../state/api_providers.dart';
import '../../state/app_state.dart';
import 'card_lists.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  /// 화면에 보이는 이름과 서버의 기간 값.
  static const _periods = {'이번 주': 'week', '이번 달': 'month', '전체': 'all'};
  var _period = _periods.keys.first;

  /// 새로고침할 때마다 추천 카드의 시작 위치를 옮깁니다.
  var _recommendStart = 0;

  /// 당겨서 새로고침하면 서버에서 다시 받고 추천 카드가 바뀝니다.
  Future<void> _refresh() async {
    setState(() => _recommendStart += 3);
    ref
      ..invalidate(interestCardsProvider)
      ..invalidate(trendingProvider)
      ..invalidate(topLikedProvider);
    try {
      ref.invalidate(newCardsProvider);
      await ref.read(newCardsProvider.future);
    } catch (_) {
      // 실패하면 이전 화면이 그대로 남습니다.
    }
  }

  Widget _empty(AsyncValue<List<TriviaCard>> newest) {
    final Widget state;
    if (newest.value != null) {
      state = const EmptyNote(
        '아직 카드가 없어요',
        message: '새 카드가 올라오면 여기서 볼 수 있어요.',
        icon: AppIcons.cards,
      );
    } else if (newest.hasError) {
      state = LoadFailed(onRetry: () => ref.invalidate(newCardsProvider));
    } else {
      return const Loading();
    }
    return CenteredState(onRefresh: _refresh, child: state);
  }

  @override
  Widget build(BuildContext context) {
    final seen = {for (final e in ref.watch(viewedProvider)) e.cardId};
    final newest = ref.watch(newCardsProvider);
    List<TriviaCard> listOf(AsyncValue<List<TriviaCard>> v) =>
        v.value ?? const [];
    final fresh = listOf(newest);
    final matched = listOf(ref.watch(interestCardsProvider));
    final hot = listOf(ref.watch(trendingProvider));
    final topLiked = listOf(ref.watch(topLikedProvider(_periods[_period]!)));
    // 관심 분야 카드에서 3장씩 돌려 가며 추천합니다. 없으면 새로 올라온 카드에서.
    final pool = matched.isEmpty ? fresh : matched;
    final recommended = [
      for (var i = 0; i < pool.length && i < 3; i++)
        pool[(_recommendStart + i) % pool.length],
    ];
    Widget dim(TriviaCard card, Widget child) =>
        Opacity(opacity: seen.contains(card.id) ? 0.78 : 1, child: child);

    return Scaffold(
      appBar: AppBar(
        title: const AppLogo(),
        actions: [
          const _Streak(),
          IconButton(
            tooltip: '검색',
            onPressed: () => context.push(Routes.search),
            icon: const AppIcon(AppIcons.search),
          ),
          const SizedBox(width: 4),
        ],
      ),
      // 당겨서 새로고침하면 추천 카드가 바뀝니다.
      body: fresh.isEmpty
          ? _empty(newest)
          : RefreshIndicator(
              onRefresh: _refresh,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(top: 12, bottom: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Recommended(
                      key: ValueKey(_recommendStart),
                      cards: recommended,
                    ),
                    const SizedBox(height: AppDimens.sectionGap),
                    const Inset(child: _QuizCard()),
                    const SizedBox(height: 10),
                    const Inset(child: AdSlot.banner()),
                    const SizedBox(height: AppDimens.sectionGap),
                    Inset(
                      child: SectionHeader(
                        '지금 화제',
                        action: '더보기',
                        onAction: () =>
                            context.push('${Routes.cardList}?kind=hot'),
                      ),
                    ),
                    HorizontalStrip(
                      children: [
                        for (final c in hot.take(8)) dim(c, _WideCard(c)),
                      ],
                    ),
                    const SizedBox(height: AppDimens.sectionGap),
                    Inset(
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '좋아요 많은 카드',
                              style: ts(14, weight: FontWeight.w700),
                            ),
                          ),
                          MoreMenu(
                            actions: [
                              for (final p in _periods.keys)
                                MenuAction(
                                  p,
                                  () => setState(() => _period = p),
                                ),
                            ],
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                children: [
                                  Text(
                                    _period,
                                    style: ts(11.5, color: AppColors.secondary),
                                  ),
                                  const AppIcon(
                                    AppIcons.down,
                                    size: 12,
                                    color: AppColors.secondary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Inset(
                      child: ListCard(
                        children: [
                          for (final (i, c) in topLiked.take(3).indexed)
                            dim(c, RankRow(rank: i + 1, card: c)),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppDimens.sectionGap),
                    const Inset(child: AdSlot.banner()),
                    const SizedBox(height: AppDimens.sectionGap),
                    Inset(
                      child: SectionHeader(
                        '새로 올라온',
                        action: '더보기',
                        onAction: () =>
                            context.push('${Routes.cardList}?kind=new'),
                      ),
                    ),
                    HorizontalStrip(
                      children: [
                        for (final c in fresh.take(8)) dim(c, _NewCard(c)),
                      ],
                    ),
                    const SizedBox(height: AppDimens.sectionGap),
                    Inset(
                      child: SectionHeader(
                        '내 관심 분야',
                        action: '편집',
                        onAction: () => context.push(Routes.interests),
                      ),
                    ),
                    Inset(
                      child: _InterestList([
                        for (final c in matched.take(4))
                          dim(c, _InterestTile(c)),
                      ]),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _Streak extends StatelessWidget {
  const _Streak();

  @override
  Widget build(BuildContext context) {
    return CardBox(
      radius: 999,
      shadow: AppShadows.chip,
      padding: const EdgeInsets.fromLTRB(9, 5, 11, 5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AppIcon(AppIcons.flameF, size: 16, color: AppColors.bookmark),
          const SizedBox(width: 4),
          Text('연속 3일', style: ts(12, weight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _Recommended extends StatelessWidget {
  const _Recommended({super.key, required this.cards});

  final List<TriviaCard> cards;

  @override
  Widget build(BuildContext context) {
    final width = (MediaQuery.sizeOf(context).width - 28) * 0.88;
    return HorizontalStrip(
      physics: _SnapPhysics(width + 10),
      children: [
        for (final c in cards)
          CardBox(
            width: width,
            onTap: () => openCard(context, c.id),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CardImage(c, height: 170, borderRadius: BorderRadius.zero),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.categoryLine,
                        style: ts(
                          11,
                          weight: FontWeight.w700,
                          color: AppColors.mintDark,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        keepAll(c.title),
                        style: ts(
                          20,
                          weight: FontWeight.w800,
                          height: 1.3,
                          spacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        keepAll(c.preview),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: ts(
                          11.5,
                          color: AppColors.summaryText,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// 카드 한 장씩 맞춰 멈추는 가로 스크롤.
class _SnapPhysics extends ScrollPhysics {
  const _SnapPhysics(this.step, {super.parent});

  final double step;

  @override
  _SnapPhysics applyTo(ScrollPhysics? ancestor) =>
      _SnapPhysics(step, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    var page = position.pixels / step;
    if (velocity < -toleranceFor(position).velocity) page -= 0.5;
    if (velocity > toleranceFor(position).velocity) page += 0.5;
    final target = (page.round() * step).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if ((target - position.pixels).abs() < toleranceFor(position).distance) {
      return null;
    }
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      target,
      velocity,
      tolerance: toleranceFor(position),
    );
  }

  @override
  bool get allowImplicitScrolling => false;
}

class _QuizCard extends ConsumerWidget {
  const _QuizCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final done = ref.watch(quizProvider).dailyDone;
    final total = dailyQuestions.length;
    return CardBox(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('오늘의 퀴즈', style: ts(14, weight: FontWeight.w700)),
                Text(
                  '$done/$total 완료 · O/X · 단답형',
                  style: ts(11.5, color: AppColors.secondary),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (var i = 0; i < total; i++)
                      Container(
                        width: 22,
                        height: 5,
                        margin: const EdgeInsets.only(right: 4),
                        decoration: BoxDecoration(
                          color: i < done ? AppColors.mint : AppColors.line,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          AppButton(
            done == total ? '결과 보기' : '풀어보기',
            height: AppDimens.buttonHeight,
            expand: false,
            onPressed: () => context.push(Routes.quiz),
          ),
        ],
      ),
    );
  }
}

class _WideCard extends StatelessWidget {
  const _WideCard(this.card);

  final TriviaCard card;

  @override
  Widget build(BuildContext context) {
    return CardBox(
      width: 232,
      onTap: () => openCard(context, card.id),
      child: Stack(
        children: [
          // 왼쪽의 4px 민트 띠.
          const Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 4,
            child: ColoredBox(color: AppColors.mint),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      keepAll(card.title),
                      style: ts(
                        15,
                        weight: FontWeight.w800,
                        height: 1.4,
                        spacing: -0.15,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      keepAll(card.oneLine),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: ts(12.5, color: AppColors.secondary, height: 1.55),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final category in card.categories) ...[
                        Pill(category, size: 9.5),
                        const SizedBox(width: 6),
                      ],
                      const Spacer(),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Stat.views(card.views),
                          Stat.likes(card.likes),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 새로 올라온: 사진이 위에 있는 작은 카드.
class _NewCard extends StatelessWidget {
  const _NewCard(this.card);

  final TriviaCard card;

  @override
  Widget build(BuildContext context) {
    final label = [card.category, ?card.newLabel].join(' · ');
    return CardBox(
      width: 156,
      onTap: () => openCard(context, card.id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardImage(card, height: 88, borderRadius: BorderRadius.zero),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: ts(10, color: AppColors.secondary)),
                const SizedBox(height: 5),
                Text(
                  keepAll(card.title),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ts(13, weight: FontWeight.w700, height: 1.45),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 내 관심 분야: 사진 없이 세로로 쌓은 타일. 칸 사이는 1px 선입니다.
class _InterestList extends StatelessWidget {
  const _InterestList(this.tiles);

  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(8),
        boxShadow: AppShadows.tileList,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, tile) in tiles.indexed) ...[
              if (i > 0) const Divider(height: 1, color: Color(0xFFE3EAEC)),
              tile,
            ],
          ],
        ),
      ),
    );
  }
}

class _InterestTile extends StatelessWidget {
  const _InterestTile(this.card);

  final TriviaCard card;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => openCard(context, card.id),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    card.category,
                    style: ts(
                      10.5,
                      weight: FontWeight.w700,
                      color: AppColors.mintDark,
                    ),
                  ),
                ),
                Stat.views(card.views),
                const SizedBox(width: 7),
                Stat.likes(card.likes),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              keepAll(card.title),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: ts(14, weight: FontWeight.w700, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}
