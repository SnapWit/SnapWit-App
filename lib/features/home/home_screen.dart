import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../data/models.dart';
import '../../shared/app_logo.dart';
import '../../shared/card_actions.dart';
import '../../shared/card_image.dart';
import '../../shared/load_failed.dart';
import '../../shared/widgets.dart';
import '../../state/api_providers.dart';
import '../../state/app_state.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  /// 화면에 보이는 이름과 서버의 기간 값.
  static const _periods = {'이번 주': 'week', '이번 달': 'month', '전체': 'all'};
  var _period = _periods.keys.first;

  /// 당겨서 새로고침하면 서버에서 다시 받고, 추천·관심 분야 카드는 새로 무작위로 고릅니다.
  /// 화제·좋아요·새로 올라온은 순위나 최신순이라 섞지 않고 다시 받기만 합니다.
  Future<void> _refresh() async {
    ref.read(homeShuffleProvider.notifier).reshuffle();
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
    final picks = ref.watch(homePicksProvider);
    final hot = listOf(ref.watch(trendingProvider));
    final topLiked = listOf(ref.watch(topLikedProvider(_periods[_period]!)));
    final recommended = picks.recommended;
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
                      key: ValueKey(
                        [for (final c in recommended) c.id].join(','),
                      ),
                      cards: recommended,
                    ),
                    const SizedBox(height: AppDimens.sectionGap),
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
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 2),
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
                              padding: const EdgeInsets.symmetric(vertical: 2),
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
                    const SizedBox(height: 8),
                    _RankPager(
                      // 기간을 바꾸면 첫 페이지부터 다시 보여 줍니다.
                      key: ValueKey(_period),
                      cards: topLiked.take(9).toList(),
                      seen: seen,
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
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 2),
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
                    // 화면 양끝까지 닿는 전폭 타일.
                    _InterestList([
                      for (final c in picks.interests) dim(c, _InterestTile(c)),
                    ]),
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
      height: 30,
      shadow: AppShadows.softChip,
      padding: const EdgeInsets.fromLTRB(9, 0, 11, 0),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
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
      padding: const EdgeInsets.fromLTRB(14, 2, 14, 6),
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
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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

/// 지금 화제: 전체가 사진인 포스터 카드 276×200.
class _WideCard extends StatelessWidget {
  const _WideCard(this.card);

  final TriviaCard card;

  static const width = 276.0;
  static const height = 200.0;
  static const flame = Color(0xFFE8590C);

  @override
  Widget build(BuildContext context) {
    return CardBox(
      width: width,
      height: height,
      radius: 14,
      borderColor: Colors.transparent,
      shadow: AppShadows.poster,
      onTap: () => openCard(context, card.id),
      child: Stack(
        fit: StackFit.expand,
        children: [
          PosterPhoto(card, height: height),
          // 아래 150px만 어두워져 흰 글씨가 읽힙니다(캔버스 ::after).
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 150,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Color(0xE012343B),
                    Color(0x8C12343B),
                    Color(0x0012343B),
                  ],
                  stops: [0, 0.55, 1],
                ),
              ),
            ),
          ),
          Positioned(
            left: 12,
            top: 12,
            child: Container(
              height: 22,
              padding: const EdgeInsets.fromLTRB(7, 0, 9, 0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(999),
                boxShadow: AppShadows.chip,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppIcon(
                    AppIcons.flameF,
                    size: 12,
                    color: Color(0xFFFF7A3D),
                  ),
                  const SizedBox(width: 3),
                  Text(
                    '오늘 ${compactCount(card.views)} 조회',
                    style: ts(10.5, weight: FontWeight.w800, color: flame),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 14,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  card.categoryLine,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(
                    10.5,
                    weight: FontWeight.w700,
                    color: const Color(0xFFBDEBDA),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  keepAll(card.title),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ts(
                    17,
                    weight: FontWeight.w800,
                    height: 1.35,
                    spacing: -0.3,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    AppIcon(
                      AppIcons.heartF,
                      size: 12,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                    const SizedBox(width: 2),
                    Text(
                      compactCount(card.likes),
                      style: ts(
                        10.5,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 카드 사진. 사진이 없으면 청록 그라데이션입니다.
class PosterPhoto extends StatelessWidget {
  const PosterPhoto(this.card, {super.key, required this.height});

  final TriviaCard card;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (card.imageUrl == null) {
      return const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF3FB6B2), Color(0xFF1B7F86)],
          ),
        ),
      );
    }
    return CardImage(card, height: height, borderRadius: BorderRadius.zero);
  }
}

/// 좋아요 많은 카드: 한 페이지에 3개씩 세로로 쌓고 가로로 넘깁니다.
class _RankPager extends StatefulWidget {
  const _RankPager({super.key, required this.cards, required this.seen});

  final List<TriviaCard> cards;
  final Set<String> seen;

  @override
  State<_RankPager> createState() => _RankPagerState();
}

class _RankPagerState extends State<_RankPager> {
  static const _perPage = 3;

  /// 카드 폭 = 화면 - 좌 14 - 우 17(359). 다음 페이지가 오른쪽에 7 보입니다.
  static const _gap = 10.0;

  PageController? _controller;
  var _page = 0;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cards = widget.cards;
    if (cards.isEmpty) return const SizedBox.shrink();
    final screen = MediaQuery.sizeOf(context).width;
    // 한 페이지 = 왼쪽 14 + 카드 + 오른쪽 10 (카드 폭 = 화면 - 31).
    final extent = screen - 7;
    final pages = (cards.length / _perPage).ceil();
    // 옆 페이지가 오른쪽에 살짝 보이도록, 페이지 폭을 화면보다 좁게 잡습니다.
    final controller = _controller ??= PageController(
      viewportFraction: extent / screen,
    );
    final height = _perPage * _RankCard.height + (_perPage - 1) * _gap + 10;
    return Column(
      children: [
        SizedBox(
          height: height,
          child: PageView.builder(
            controller: controller,
            padEnds: false,
            itemCount: pages,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (context, p) {
              final slice = cards.skip(p * _perPage).take(_perPage).toList();
              return Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 10, 10),
                child: Column(
                  children: [
                    for (final (i, c) in slice.indexed) ...[
                      if (i > 0) const SizedBox(height: _gap),
                      Opacity(
                        opacity: widget.seen.contains(c.id) ? 0.78 : 1,
                        child: _RankCard(rank: p * _perPage + i + 1, card: c),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < pages; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: i == _page ? 16 : 6,
                height: 6,
                margin: const EdgeInsets.symmetric(horizontal: 2.5),
                decoration: BoxDecoration(
                  color: i == _page ? AppColors.mint : const Color(0xFFD4DEE0),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _RankCard extends StatelessWidget {
  const _RankCard({required this.rank, required this.card});

  final int rank;
  final TriviaCard card;

  static const height = 72.0;
  static const _photoWidth = 150.0;

  @override
  Widget build(BuildContext context) {
    return CardBox(
      height: height,
      radius: 14,
      shadow: AppShadows.cardStrong,
      onTap: () => openCard(context, card.id),
      child: Stack(
        children: [
          // 사진은 카드 뒤 오른쪽 150폭, 왼쪽으로 갈수록 흐려집니다(글자 자리를 밀지 않음).
          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            width: _photoWidth,
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (rect) => const LinearGradient(
                colors: [Color(0x00FFFFFF), Color(0xFFFFFFFF)],
                stops: [0, 0.7],
              ).createShader(rect),
              child: PosterPhoto(card, height: height),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                SizedBox(
                  width: 26,
                  height: 32,
                  child: Center(
                    child: Text(
                      '$rank',
                      style: ts(
                        22,
                        weight: FontWeight.w900,
                        color: rank == 1
                            ? const Color(0xFFE8590C)
                            : const Color(0xFF1B9B6C),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 70),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          keepAll(card.title),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ts(14, weight: FontWeight.w700, height: 1.4),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          card.category,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ts(10.5, color: AppColors.secondary),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            right: 16,
            bottom: 12,
            child: Row(
              children: [
                const AppIcon(
                  AppIcons.heartF,
                  size: 12,
                  color: AppColors.wrong,
                ),
                const SizedBox(width: 2),
                Text(
                  compactCount(card.likes),
                  style: ts(
                    10.5,
                    weight: FontWeight.w700,
                    color: AppColors.secondary,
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
                Text(
                  label,
                  style: ts(
                    10,
                    weight: FontWeight.w500,
                    color: AppColors.secondary,
                  ),
                ),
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
        boxShadow: AppShadows.tileList,
      ),
      child: ClipRect(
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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                Stat.views(card.views, iconSize: 12),
                const SizedBox(width: 3),
                Stat.likes(card.likes, iconSize: 12),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              keepAll(card.title),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: ts(14, weight: FontWeight.w700, height: 1.45),
            ),
          ],
        ),
      ),
    );
  }
}
