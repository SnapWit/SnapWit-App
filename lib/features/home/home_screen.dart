import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../data/models.dart';
import '../../data/sample_data.dart';
import '../../shared/app_logo.dart';
import '../../shared/card_actions.dart';
import '../../shared/widgets.dart';
import '../../state/app_state.dart';
import 'card_lists.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static const _periods = ['이번 주', '이번 달', '전체'];
  var _period = _periods.first;

  /// 새로고침할 때마다 추천 카드의 시작 위치를 옮깁니다.
  var _recommendStart = 0;

  @override
  Widget build(BuildContext context) {
    final seen = {for (final e in ref.watch(viewedProvider)) e.cardId};
    final interests = ref.watch(interestsProvider);
    final matched = [
      ...cards.where((c) => c.categories.any(interests.contains)),
    ];
    final recommended = [
      for (var i = 0; i < 3; i++) cards[(_recommendStart + i) % cards.length],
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
      body: RefreshIndicator(
        onRefresh: () async => setState(() => _recommendStart += 3),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(top: 10, bottom: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Recommended(key: ValueKey(_recommendStart), cards: recommended),
              const SizedBox(height: 10),
              const Inset(child: _QuizCard()),
              const SizedBox(height: 10),
              const Inset(child: AdSlot.banner()),
              const SizedBox(height: AppDimens.sectionGap),
              Inset(
                child: SectionHeader(
                  '지금 화제',
                  subtitle: '지금 많이 보는 카드예요',
                  action: '더보기',
                  onAction: () => context.push('${Routes.cardList}?kind=hot'),
                ),
              ),
              HorizontalStrip(
                children: [
                  for (final c in [cards[2], cards[0], cards[1], cards[5]])
                    dim(c, _WideCard(c)),
                ],
              ),
              const SizedBox(height: AppDimens.sectionGap),
              Inset(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '좋아요 많은 카드',
                            style: ts(
                              18,
                              weight: FontWeight.w800,
                              spacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '많은 사람이 좋아한 카드예요',
                            style: ts(12.5, color: AppColors.secondary),
                          ),
                        ],
                      ),
                    ),
                    // 순위 데이터가 없어 지금은 기간 이름만 바뀝니다.
                    MoreMenu(
                      actions: [
                        for (final p in _periods)
                          MenuAction(p, () => setState(() => _period = p)),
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
                    for (final (i, c) in cards.take(3).indexed)
                      dim(c, RankRow(rank: i + 1, card: c)),
                  ],
                ),
              ),
              const SizedBox(height: AppDimens.sectionGap),
              const Inset(child: AdSlot.banner()),
              const SizedBox(height: AppDimens.sectionGap),
              Inset(
                child: SectionHeader(
                  '내 관심 분야',
                  subtitle: '고른 분야의 카드만 모았어요',
                  action: '편집',
                  onAction: () => context.push(Routes.interests),
                ),
              ),
              HorizontalStrip(
                children: [
                  for (final c in matched.isEmpty ? cards : matched)
                    dim(c, _MiniCard(c)),
                ],
              ),
              const SizedBox(height: AppDimens.sectionGap),
              Inset(
                child: SectionHeader(
                  '새로 올라온',
                  subtitle: '방금 정리된 따끈한 카드예요',
                  action: '더보기',
                  onAction: () => context.push('${Routes.cardList}?kind=new'),
                ),
              ),
              Inset(
                child: ListCard(
                  children: [
                    for (final c in cards.where((c) => c.newLabel != null))
                      dim(c, CompactRow(c)),
                  ],
                ),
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
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
                  style: ts(11.5, color: AppColors.summaryText, height: 1.6),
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
      padding: const EdgeInsets.all(14),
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
                  children: [Stat.views(card.views), Stat.likes(card.likes)],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniCard extends StatelessWidget {
  const _MiniCard(this.card);

  final TriviaCard card;

  @override
  Widget build(BuildContext context) {
    return CardBox(
      width: 132,
      constraints: const BoxConstraints(minHeight: 118),
      onTap: () => openCard(context, card.id),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            card.category,
            style: ts(10, weight: FontWeight.w500, color: AppColors.secondary),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(
              keepAll(card.title),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: ts(
                13,
                weight: FontWeight.w700,
                height: 1.4,
                spacing: -0.13,
              ),
            ),
          ),
          Wrap(
            spacing: 7,
            children: [
              Stat.views(card.views),
              card.newLabel == null
                  ? Stat.likes(card.likes)
                  : Text(card.newLabel!, style: ts(9.5, color: AppColors.meta)),
            ],
          ),
        ],
      ),
    );
  }
}
