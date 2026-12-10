import 'dart:async';

import 'package:flutter/gestures.dart' show kMinFlingVelocity;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../data/models.dart';
import '../../shared/card_actions.dart';
import '../../shared/load_failed.dart';
import '../../shared/search_pill.dart';
import '../../shared/widgets.dart';
import '../../state/api_providers.dart';
import '../../state/app_state.dart';
import 'short_card.dart';
import 'source_sheet.dart';

/// 광고 건너뛰기까지의 시간(초).
const adSkipSeconds = 5;

/// 손을 뗐을 때 다음/이전 카드로 넘어가는 최소 이동 비율(카드 한 장 폭 기준).
const shortsSnapThreshold = 0.28;

/// 가로로 넘길 때, 일정 비율(또는 일정 속도) 이상 넘어갔으면 손을 떼도 다음/이전
/// 카드로 자동으로 넘어가고, 못 미치면 원래 카드로 돌아옵니다. 중간에 멈추지 않습니다.
class SnapPagePhysics extends ScrollPhysics {
  const SnapPagePhysics({
    required this.origin,
    required this.locked,
    super.parent,
  });

  /// 지금 자리 잡은 페이지 번호(드래그를 시작한 카드).
  final int Function() origin;

  /// 참이면 손으로 넘길 수 없습니다(광고 대기 중).
  final bool Function() locked;

  @override
  SnapPagePhysics applyTo(ScrollPhysics? ancestor) => SnapPagePhysics(
    origin: origin,
    locked: locked,
    parent: buildParent(ancestor),
  );

  @override
  bool shouldAcceptUserOffset(ScrollMetrics position) => !locked();

  @override
  double get minFlingVelocity => kMinFlingVelocity;

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    final extent =
        position.viewportDimension *
        (position is PageMetrics ? position.viewportFraction : 1.0);
    if (extent <= 0) return null;
    final from = origin();
    final page = position.pixels / extent;
    final moved = page - from;
    var target = from;
    if (velocity >= minFlingVelocity) {
      target = from + 1;
    } else if (velocity <= -minFlingVelocity) {
      target = from - 1;
    } else if (moved >= shortsSnapThreshold) {
      target = from + 1;
    } else if (moved <= -shortsSnapThreshold) {
      target = from - 1;
    }
    final end = target * extent;
    if ((end - position.pixels).abs() < toleranceFor(position).distance &&
        velocity.abs() < toleranceFor(position).velocity) {
      return null;
    }
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      end,
      velocity,
      tolerance: toleranceFor(position),
    );
  }

  @override
  bool get allowImplicitScrolling => false;
}

/// 넘겨 보는 항목. null은 광고 카드입니다.
///
/// 디자인대로 세 번째에 광고를 넣고, 이후에는 카드 9장마다 넣습니다.
List<int?> shortsSlides(int cardCount) {
  final slides = <int?>[];
  for (var i = 0; i < cardCount; i++) {
    if (i == 2 || (i > 2 && (i - 2) % 9 == 0)) slides.add(null);
    slides.add(i);
  }
  return slides;
}

/// 이미 5초를 기다린 광고 카드 자리(slot) 번호. 다시 돌아와도 또 기다리지 않게 합니다.
/// 피드를 새로 받으면 광고도 새로 시작합니다.
final watchedAdsProvider = Provider<Set<int>>((ref) => <int>{});

/// 서버에서 숏츠 카드를 받아 와 [_ShortsPager]에 넘깁니다.
class ShortsScreen extends ConsumerWidget {
  const ShortsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Future<void> refresh() async {
      try {
        ref.read(watchedAdsProvider).clear();
        ref.invalidate(shortsFeedProvider);
        await ref.read(shortsDeckProvider.future);
      } catch (_) {
        // 실패하면 이전 화면이 그대로 남습니다.
      }
    }

    return ref
        .watch(shortsDeckProvider)
        .when(
          skipError: true,
          data: (cards) => cards.isEmpty
              ? Scaffold(
                  body: SafeArea(
                    child: CenteredState(
                      onRefresh: refresh,
                      child: const EmptyNote(
                        '아직 카드가 없어요',
                        message: '새 카드가 올라오면 여기서 볼 수 있어요.',
                        icon: AppIcons.cards,
                      ),
                    ),
                  ),
                )
              // 새로 받은 목록은 첫 카드부터 다시 보여 줍니다.
              : _ShortsPager(
                  key: ObjectKey(cards),
                  cards: cards,
                  onRefresh: refresh,
                ),
          loading: () => const Scaffold(body: Loading()),
          error: (_, _) => Scaffold(
            body: SafeArea(
              child: CenteredState(
                onRefresh: refresh,
                child: LoadFailed(
                  onRetry: () => ref.invalidate(shortsFeedProvider),
                ),
              ),
            ),
          ),
        );
  }
}

class _ShortsPager extends ConsumerStatefulWidget {
  const _ShortsPager({super.key, required this.cards, required this.onRefresh});

  final List<TriviaCard> cards;
  final RefreshCallback onRefresh;

  @override
  ConsumerState<_ShortsPager> createState() => _ShortsScreenState();
}

class _ShortsScreenState extends ConsumerState<_ShortsPager> {
  /// 카드 양옆에 이웃 카드가 6px씩 보이도록, 페이지 폭을 (화면 − 18)로 잡습니다.
  /// 카드는 페이지 안쪽 3px 여백을 두어 화면 가장자리에서 12px 떨어집니다.
  late final _pages = PageController(
    initialPage: _start,
    viewportFraction:
        (MediaQuery.sizeOf(context).width - 18) /
        MediaQuery.sizeOf(context).width,
  );

  /// 값은 `widget.cards`의 번호이고, null은 광고 카드입니다.
  late final _slides = shortsSlides(widget.cards.length);
  late final _watchedAds = ref.read(watchedAdsProvider);

  /// 처음에는 한가운데쯤에서 시작해, 앞으로도 뒤로도 끝없이 넘길 수 있습니다.
  /// 화면 번호(page)를 자리(slot)로 바꾸는 것은 [_slotOf]입니다.
  late final _start = _slides.length * 1000;
  late var _page = _start;

  /// 손으로 넘기기 시작한 순간의 페이지. 스냅은 이 카드를 기준으로 얼마나 넘겼는지 봅니다.
  late var _dragOrigin = _start;
  var _folded = false;

  var _countdown = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _record(_page));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pages.dispose();
    super.dispose();
  }

  /// 화면 번호에 해당하는 [_slides]의 자리.
  int _slotOf(int page) => page % _slides.length;

  void _record(int page) {
    final id = _slides[_slotOf(page)];
    if (mounted && id != null) {
      final card = widget.cards[id];
      ref.read(viewedProvider.notifier).record(card.id);
      ref.read(cardApiProvider).markViewed(card.id);
    }
  }

  void _onPage(int page) {
    _timer?.cancel();
    final slot = _slotOf(page);
    final lockedAd = _slides[slot] == null && !_watchedAds.contains(slot);
    setState(() {
      _page = page;
      _countdown = lockedAd ? adSkipSeconds : 0;
    });
    if (lockedAd) {
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        setState(() => _countdown--);
        if (_countdown <= 0) {
          // 다 기다렸으면 넘기지 않고 지나가도 다시 기다리지 않습니다.
          _watchedAds.add(slot);
          timer.cancel();
        }
      });
    }
    _record(page);
  }

  void _skip() {
    _watchedAds.add(_slotOf(_page));
    _pages.nextPage(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cardId = _slides[_slotOf(_page)];
    return Scaffold(
      backgroundColor: AppColors.feedBackground,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // 검색창은 항상 보입니다.
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => context.push(Routes.search),
                child: SearchPill(onTap: () {}),
              ),
            ),
            Expanded(child: _pager(cardId)),
          ],
        ),
      ),
    );
  }

  Widget _pager(int? cardId) {
    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: widget.onRefresh,
          // 가로 PageView는 당길 수 없어, 그 안 카드의 세로 스크롤을 듣습니다.
          notificationPredicate: (n) => n.depth == 1,
          child: NotificationListener<ScrollStartNotification>(
            onNotification: (n) {
              if (n.depth == 0) _dragOrigin = _page;
              return false;
            },
            child: PageView.builder(
              controller: _pages,
              // 자동으로 넘기는 규칙은 [SnapPagePhysics]가 맡습니다(기본 스냅은 끕니다).
              pageSnapping: false,
              // 광고는 시간이 지나기 전에는 넘길 수 없습니다.
              physics: SnapPagePhysics(
                origin: () => _dragOrigin,
                locked: () => _countdown > 0,
              ),
              // itemCount를 주지 않아 끝이 없고, 자리는 번호를 나머지로 구합니다.
              onPageChanged: _onPage,
              itemBuilder: (context, i) {
                final id = _slides[_slotOf(i)];
                return _PageFlip(
                  controller: _pages,
                  index: i,
                  fallback: _page,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(3, 8, 3, 12),
                    child: id == null
                        ? _AdPeekMask(
                            controller: _pages,
                            index: i,
                            fallback: _page,
                            child: _AdCard(
                              countdown: i == _page ? _countdown : 0,
                              onSkip: _skip,
                            ),
                          )
                        : ShortCard(
                            card: widget.cards[id],
                            onSources: () =>
                                showSourceSheet(context, widget.cards[id]),
                          ),
                  ),
                );
              },
            ),
          ),
        ),
        if (cardId != null)
          Positioned(
            right: 28,
            bottom: 82,
            child: _Rail(
              card: widget.cards[cardId],
              folded: _folded,
              onFold: () => setState(() => _folded = !_folded),
            ),
          ),
      ],
    );
  }
}

/// 넘기는 동안 카드가 살짝 기울고 아래로 내려갔다가 제자리로 돌아옵니다.
class _PageFlip extends StatelessWidget {
  const _PageFlip({
    required this.controller,
    required this.index,
    required this.fallback,
    required this.child,
  });

  final PageController controller;
  final int index;

  /// 아직 위치를 모를 때(첫 화면) 현재 페이지 번호.
  final int fallback;
  final Widget child;

  /// 한 페이지 떨어졌을 때의 기울기(라디안)와 아래로 내려가는 정도(px).
  static const _tilt = 0.09;
  static const _drop = 28.0;

  /// 이웃 카드는 현재 카드보다 작게 보입니다(위로 34, 아래로 38쯤 짧게).
  static const _neighborScale = 0.85;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      child: child,
      builder: (context, child) {
        final page = controller.hasClients && controller.position.haveDimensions
            ? controller.page ?? fallback.toDouble()
            : fallback.toDouble();
        final delta = (page - index).clamp(-1.0, 1.0);
        return Transform(
          alignment: Alignment.bottomCenter,
          transform: Matrix4.identity()
            ..translateByDouble(0.0, delta.abs() * _drop, 0.0, 1.0)
            ..rotateZ(-delta * _tilt)
            ..scaleByDouble(
              1 - delta.abs() * (1 - _neighborScale),
              1 - delta.abs() * (1 - _neighborScale),
              1.0,
              1.0,
            ),
          child: child,
        );
      },
    );
  }
}

/// 넘기는 도중에 옆으로 보이는 광고 카드를 가립니다. 광고는 카드가 제자리에 완전히
/// 자리 잡은 뒤에야 보여서, 반쯤 넘겨 보고 광고를 피하는 일이 없습니다.
class _AdPeekMask extends StatelessWidget {
  const _AdPeekMask({
    required this.controller,
    required this.index,
    required this.fallback,
    required this.child,
  });

  final PageController controller;
  final int index;
  final int fallback;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      child: child,
      builder: (context, child) {
        final page = controller.hasClients && controller.position.haveDimensions
            ? controller.page ?? fallback.toDouble()
            : fallback.toDouble();
        if ((page - index).abs() < 0.01) return child!;
        return DecoratedBox(
          key: const ValueKey('ad-peek-mask'),
          decoration: BoxDecoration(
            color: AppColors.feedBackground,
            borderRadius: BorderRadius.circular(AppDimens.shortsCardRadius),
          ),
          child: const SizedBox.expand(),
        );
      },
    );
  }
}

class _AdCard extends StatelessWidget {
  const _AdCard({required this.countdown, required this.onSkip});

  final int countdown;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final ready = countdown <= 0;
    return DashedBox(
      striped: true,
      radius: AppDimens.shortsCardRadius,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '대형 자유형 배너 (카드 영역 전체)',
                    style: ts(13, color: AppColors.secondary),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '광고 표시와 제목, 설명은 광고 안에 포함돼요',
                    textAlign: TextAlign.center,
                    style: ts(11.5, color: AppColors.secondary),
                  ),
                ],
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    ready ? '넘길 수 있어요' : '잠시 후 넘길 수 있어요',
                    style: ts(12, color: AppColors.secondary),
                  ),
                ),
                Material(
                  color: ready ? AppColors.ink : AppColors.line,
                  borderRadius: BorderRadius.circular(6),
                  child: InkWell(
                    onTap: ready ? onSkip : null,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      child: Text(
                        ready ? '건너뛰기' : '$countdown초 후 건너뛰기',
                        style: ts(
                          13,
                          weight: FontWeight.w700,
                          color: ready ? Colors.white : AppColors.meta,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 카드 위에 떠 있는 좋아요, 북마크, 옵션 버튼.
class _Rail extends ConsumerWidget {
  const _Rail({required this.card, required this.folded, required this.onFold});

  final TriviaCard card;
  final bool folded;
  final VoidCallback onFold;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final library = ref.watch(libraryProvider);
    final loggedIn = ref.watch(sessionProvider).loggedIn;
    final liked = loggedIn && library.liked.contains(card.id);
    final saved = loggedIn && library.bookmarked(card.id);
    return Column(
      children: [
        _Float(
          label: folded ? '버튼 펼치기' : '버튼 접기',
          onTap: onFold,
          child: AppIcon(
            folded ? AppIcons.up : AppIcons.down,
            size: 20,
            color: Colors.white,
          ),
        ),
        if (!folded) ...[
          _Float(
            label: '좋아요',
            onTap: () => toggleLike(context, ref, card.id),
            child: AppIcon(
              liked ? AppIcons.heartF : AppIcons.heart,
              size: 27,
              color: liked ? AppColors.like : Colors.white,
            ),
          ),
          _Float(
            label: '북마크',
            onTap: () => bookmark(context, ref, card.id),
            child: AppIcon(
              saved ? AppIcons.bmF : AppIcons.bm,
              size: 27,
              color: saved ? AppColors.bookmark : Colors.white,
            ),
          ),
          _Float(
            child: MoreMenu(
              actions: shareAndReport(context, card),
              child: const SizedBox.square(
                dimension: 44,
                child: Center(
                  child: AppIcon(AppIcons.more, size: 27, color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// 가장자리로 흐려지는 어두운 원 위의 버튼.
class _Float extends StatelessWidget {
  const _Float({required this.child, this.onTap, this.label});

  final Widget child;
  final VoidCallback? onTap;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final body = Container(
      width: 54,
      height: 54,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [Color(0x66081A1E), Color(0x38081A1E), Color(0x00081A1E)],
          stops: [0, 0.5, 1],
        ),
      ),
      child: child,
    );
    if (onTap == null) return body;
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(onTap: onTap, child: body),
    );
  }
}
