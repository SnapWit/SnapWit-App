import 'dart:async';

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

/// 이미 5초를 기다린 광고 카드 번호. 다시 돌아와도 또 기다리지 않게 합니다.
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
        await ref.read(shortsFeedProvider.future);
      } catch (_) {
        // 실패하면 이전 화면이 그대로 남습니다.
      }
    }

    return ref
        .watch(shortsFeedProvider)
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
  final _pages = PageController();

  /// 값은 `widget.cards`의 번호이고, null은 광고 카드입니다.
  late final _slides = shortsSlides(widget.cards.length);
  late final _watchedAds = ref.read(watchedAdsProvider);
  var _index = 0;
  var _folded = false;

  /// 검색창은 화면에 들어오면 보이고, 카드를 넘기면 위로 올라가 가려집니다.
  var _searchShown = true;
  var _countdown = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _record(_index));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pages.dispose();
    super.dispose();
  }

  void _record(int index) {
    final slot = _slides[index];
    if (mounted && slot != null) {
      final card = widget.cards[slot];
      ref.read(viewedProvider.notifier).record(card.id);
      ref.read(cardApiProvider).markViewed(card.id);
    }
  }

  void _onPage(int index) {
    _timer?.cancel();
    final lockedAd = _slides[index] == null && !_watchedAds.contains(index);
    setState(() {
      _index = index;
      _searchShown = false;
      _countdown = lockedAd ? adSkipSeconds : 0;
    });
    if (lockedAd) {
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        setState(() => _countdown--);
        if (_countdown <= 0) {
          // 다 기다렸으면 넘기지 않고 지나가도 다시 기다리지 않습니다.
          _watchedAds.add(index);
          timer.cancel();
        }
      });
    }
    _record(index);
  }

  void _skip() {
    _watchedAds.add(_index);
    _pages.nextPage(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cardId = _slides[_index];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Column(
              children: [
                AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  alignment: Alignment.topCenter,
                  child: _searchShown
                      ? Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => context.push(Routes.search),
                            child: SearchPill(onTap: () {}),
                          ),
                        )
                      : const SizedBox(width: double.infinity),
                ),
                Expanded(child: _pager(cardId)),
              ],
            ),
            // 가려졌을 때 맨 위 줄을 누르면 다시 내려옵니다.
            if (!_searchShown)
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: 24,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () => setState(() => _searchShown = true),
                ),
              ),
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
          child: PageView.builder(
            controller: _pages,
            // 광고는 시간이 지나기 전에는 넘길 수 없습니다.
            physics: _countdown > 0
                ? const NeverScrollableScrollPhysics()
                : const PageScrollPhysics(),
            itemCount: _slides.length,
            onPageChanged: _onPage,
            itemBuilder: (context, i) {
              final id = _slides[i];
              return _PageFlip(
                controller: _pages,
                index: i,
                fallback: _index,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: id == null
                      ? _AdCard(
                          countdown: i == _index ? _countdown : 0,
                          onSkip: _skip,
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
            ..rotateZ(-delta * _tilt),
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
