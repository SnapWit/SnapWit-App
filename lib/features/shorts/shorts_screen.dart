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
    required this.current,
    required this.locked,
    required this.onSettle,
    super.parent,
  });

  /// 지금 자리 잡은 페이지 번호(드래그를 시작한 카드).
  final int Function() origin;

  /// 화면에 보이는 페이지 번호. 잠겼을 때는 이 페이지에 머뭅니다.
  final int Function() current;

  /// 참이면 손으로 넘길 수 없습니다(광고 대기 중).
  final bool Function() locked;

  /// 손을 뗀 뒤 [from]에서 [target]으로 넘기기로 확정된 순간에 불립니다.
  final void Function(int from, int target) onSettle;

  @override
  SnapPagePhysics applyTo(ScrollPhysics? ancestor) => SnapPagePhysics(
    origin: origin,
    current: current,
    locked: locked,
    onSettle: onSettle,
    parent: buildParent(ancestor),
  );

  // 드래그 가능 여부는 한 번만 정해져 바뀌지 않으므로, 잠금은 움직임 자체를 0으로 막습니다.
  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) =>
      locked() ? 0.0 : super.applyPhysicsToUserOffset(position, offset);

  /// 한 번의 손짓으로는 시작한 카드에서 앞뒤 한 장까지만 갑니다.
  /// 길게 끌어도 광고가 끼어들 자리를 건너뛰지 못하게 막습니다.
  @override
  double applyBoundaryConditions(ScrollMetrics position, double value) {
    final extent =
        position.viewportDimension *
        (position is PageMetrics ? position.viewportFraction : 1.0);
    if (extent <= 0) return 0;
    final from = origin();
    final low = (from - 1) * extent;
    final high = (from + 1) * extent;
    if (value < position.pixels && position.pixels <= low) {
      return value - position.pixels; // 이미 앞쪽 끝
    }
    if (high <= position.pixels && position.pixels < value) {
      return value - position.pixels; // 이미 뒤쪽 끝
    }
    if (value < low && low < position.pixels) return value - low;
    if (position.pixels < high && high < value) return value - high;
    return 0;
  }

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
    if (locked()) {
      // 광고 대기 중에는 속도와 상관없이 광고 카드에 머뭅니다.
      target = current();
    } else {
      if (velocity >= minFlingVelocity) {
        target = from + 1;
      } else if (velocity <= -minFlingVelocity) {
        target = from - 1;
      } else if (moved >= shortsSnapThreshold) {
        target = from + 1;
      } else if (moved <= -shortsSnapThreshold) {
        target = from - 1;
      }
      if (target != from) onSettle(from, target);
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

/// 카드 번호 [k] 앞에 광고가 들어갈 차례인지. 세 번째 카드 앞, 이후 9장마다입니다.
bool shortsAdDue(int k) => k == 2 || (k - 2) % 9 == 0;

/// 넘겨 보는 한 칸. [card]는 카드의 순번(끝없이 이어지므로 음수도 가능),
/// [ad]는 그 순번 카드 앞에 끼어든 광고입니다.
class _Entry {
  const _Entry.card(this.n) : isAd = false;
  const _Entry.ad(this.n) : isAd = true;
  final int n;
  final bool isAd;
}

/// 이미 5초를 기다린 광고(그 앞 카드 순번)의 번호. 다시 돌아와도 또 기다리지 않게 합니다.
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
    initialPage: _origin0,
    viewportFraction:
        (MediaQuery.sizeOf(context).width - 18) /
        MediaQuery.sizeOf(context).width,
  );

  /// 넘기기로 확정되는 순간 끼어든 광고들(그 앞 카드 순번). 미리 자리를 잡아 두지 않습니다.
  final _positiveAds = <int>[]; // 오름차순
  final _nonPositiveAds = <int>[]; // 내림차순
  late final _watchedAds = ref.read(watchedAdsProvider);

  /// 순번 0인 카드가 놓인 페이지. 광고가 끼어들면 보던 카드가 제자리에 있도록 옮깁니다.
  /// 앞으로도 뒤로도 끝없이 넘길 수 있게 한참 가운데에서 시작합니다.
  var _origin0 = 100000;
  late var _page = _origin0;

  /// 손으로 넘기기 시작한 순간의 페이지. 스냅은 이 카드를 기준으로 얼마나 넘겼는지 봅니다.
  late var _dragOrigin = _origin0;
  var _folded = false;

  var _countdown = 0;
  int? _countingAd;
  Timer? _timer;

  /// [page]에 놓인 것.
  _Entry _entryAt(int page) {
    final d = page - _origin0;
    var n = 0;
    if (d >= 0) {
      for (final j in _positiveAds) {
        final adPage = _origin0 + j + n;
        if (page == adPage) return _Entry.ad(j);
        if (page < adPage) break;
        n++;
      }
      return _Entry.card(d - n);
    }
    for (final j in _nonPositiveAds) {
      final adPage = _origin0 + j - n - 1;
      if (page == adPage) return _Entry.ad(j);
      if (page > adPage) break;
      n++;
    }
    return _Entry.card(d + n);
  }

  /// 순번 [k] 카드가 놓인 페이지.
  int _pageOfCard(int k) => k >= 0
      ? _origin0 + k + _positiveAds.where((j) => j <= k).length
      : _origin0 + k - _nonPositiveAds.where((j) => j > k).length;

  TriviaCard _cardOf(int n) => widget.cards[n % widget.cards.length];

  /// 넘기기로 확정된 순간, 도착할 자리가 광고 차례인 카드이면 그 자리에 광고를 끼웁니다.
  /// 다음(또는 이전) 카드는 광고 뒤로 한 칸 밀리고, 보던 카드는 제자리에 있습니다.
  void _onSettle(int from, int target) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final here = _entryAt(from);
      final dest = _entryAt(target);
      if (here.isAd || dest.isAd) return;
      // 앞으로 가면 도착할 카드 앞에, 뒤로 가면 보던 카드 앞에 광고가 들어갑니다.
      final j = target > from ? dest.n : here.n;
      if (!shortsAdDue(j)) return;
      setState(() {
        if (j > 0) {
          _positiveAds
            ..add(j)
            ..sort();
        } else {
          _nonPositiveAds
            ..add(j)
            ..sort((x, y) => y.compareTo(x));
        }
        _origin0 += from - _pageOfCard(here.n);
      });
      // 반쯤 넘어간 카드가 이미 현재 페이지로 잡혔어도 광고 대기를 시작합니다.
      _enter(_page);
    });
  }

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

  void _record(int page) {
    final e = _entryAt(page);
    if (mounted && !e.isAd) {
      final card = _cardOf(e.n);
      ref.read(viewedProvider.notifier).record(card.id);
      ref.read(cardApiProvider).markViewed(card.id);
    }
  }

  /// 지금 화면 위치에서 가장 가까운 페이지.
  int _nearestPage() => _pages.hasClients && _pages.position.haveDimensions
      ? _pages.page!.round()
      : _page;

  void _onPage(int page) {
    _page = page;
    _enter(page);
  }

  /// [page]에 들어섰을 때 광고라면 5초 대기를 시작합니다.
  void _enter(int page) {
    final e = _entryAt(page);
    if (e.isAd && _countingAd == e.n && _countdown > 0) return;
    _timer?.cancel();
    _countingAd = null;
    final lockedAd = e.isAd && !_watchedAds.contains(e.n);
    setState(() {
      _page = page;
      _countdown = lockedAd ? adSkipSeconds : 0;
    });
    if (lockedAd) {
      _countingAd = e.n;
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        setState(() => _countdown--);
        if (_countdown <= 0) {
          // 다 기다렸으면 넘기지 않고 지나가도 다시 기다리지 않습니다.
          _watchedAds.add(e.n);
          timer.cancel();
        }
      });
    }
    _record(page);
  }

  void _skip() {
    final e = _entryAt(_page);
    if (e.isAd) _watchedAds.add(e.n);
    _pages.nextPage(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final entry = _entryAt(_page);
    final cardId = entry.isAd ? null : entry.n;
    return Scaffold(
      backgroundColor: AppColors.feedBackground,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Positioned.fill(top: _searchBarHeight, child: _pager(cardId)),
            // 검색창은 항상 보입니다. 흰 상단 바(높이 69) 안에 있고 그림자가 아래 회색 영역 위로 드리웁니다.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                height: _searchBarHeight,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.card,
                  boxShadow: AppShadows.bar,
                ),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => context.push(Routes.search),
                  child: SearchPill(
                    onTap: () {},
                    borderWidth: 1,
                    shadow: AppShadows.softChip,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const _searchBarHeight = 69.0;

  Widget _pager(int? cardN) {
    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: widget.onRefresh,
          // 가로 PageView는 당길 수 없어, 그 안 카드의 세로 스크롤을 듣습니다.
          notificationPredicate: (n) => n.depth == 1,
          // 넘어가는 중에 다시 손을 대면 스크롤 시작 알림이 오지 않으므로,
          // 손이 닿는 순간 지금 자리를 기준 카드로 잡습니다.
          child: Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (_) => _dragOrigin = _nearestPage(),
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
                  current: () => _page,
                  locked: () => _countdown > 0,
                  onSettle: _onSettle,
                ),
                // itemCount를 주지 않아 끝이 없고, 자리는 번호를 나머지로 구합니다.
                onPageChanged: _onPage,
                itemBuilder: (context, i) {
                  final e = _entryAt(i);
                  return _PageFlip(
                    controller: _pages,
                    index: i,
                    fallback: _page,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(3, 8, 3, 12),
                      child: e.isAd
                          ? _AdCard(
                              countdown: i == _page ? _countdown : 0,
                              onSkip: _skip,
                            )
                          : ShortCard(
                              card: _cardOf(e.n),
                              onSources: () =>
                                  showSourceSheet(context, _cardOf(e.n)),
                            ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        if (cardN != null)
          Positioned(
            right: 28,
            bottom: 82,
            child: _Rail(
              card: _cardOf(cardN),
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
                    // 캔버스 .skip: 높이 34, 좌우 14, 글 길이만큼.
                    child: Container(
                      height: 34,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      alignment: Alignment.center,
                      child: Center(
                        widthFactor: 1,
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
