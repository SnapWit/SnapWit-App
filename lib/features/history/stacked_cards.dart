/// 아래 카드가 위 카드를 살짝 덮는 쌓인 카드 목록.
library;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../data/models.dart';
import '../../shared/card_actions.dart';
import '../../shared/card_image.dart';
import '../../shared/widgets.dart';

const _overlap = 56.0;

class StackedCards extends StatelessWidget {
  const StackedCards({super.key, required this.children});

  final List<StackCard> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, card) in children.indexed)
          if (i == children.length - 1)
            _Spotlight(key: card.key, child: card)
          else
            _Tuck(
              key: card.key,
              child: _Spotlight(child: card._covered()),
            ),
      ],
    );
  }
}

class StackCard extends StatelessWidget {
  const StackCard({
    super.key,
    required this.card,
    required this.actions,
    this.time,
    this.covered = false,
  });

  final TriviaCard card;
  final List<MenuAction> actions;
  final String? time;

  /// 다음 카드에 아래가 덮이는지.
  final bool covered;

  StackCard _covered() =>
      StackCard(card: card, actions: actions, time: time, covered: true);

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(14));
    return DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Color(0x2412343B),
            offset: Offset(0, -4),
            blurRadius: 8,
            spreadRadius: -4,
          ),
        ],
      ),
      child: Material(
        color: AppColors.card,
        shape: const RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: AppColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => openCard(context, card.id),
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, covered ? 70 : 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Pill(card.category),
                    const Spacer(),
                    if (time != null)
                      Text(time!, style: ts(10, color: AppColors.secondary)),
                    const SizedBox(width: 2),
                    MoreMenu(actions: actions, size: 18),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            keepAll(card.title),
                            style: ts(
                              16,
                              weight: FontWeight.w800,
                              height: 1.35,
                              spacing: -0.16,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            keepAll(card.preview),
                            style: ts(
                              12,
                              color: AppColors.bodyText,
                              height: 1.55,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // 오른쪽 사진 72×72, 모서리 8, 글과 12 간격. 없으면 회색 칸과 아이콘.
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 72,
                      height: 72,
                      child: CardImage(
                        card,
                        height: 72,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 화면 가운데에 가까운 카드를 더 크고 선명하게 보여 줍니다.
class _Spotlight extends StatefulWidget {
  const _Spotlight({super.key, required this.child});

  final Widget child;

  @override
  State<_Spotlight> createState() => _SpotlightState();
}

class _SpotlightState extends State<_Spotlight> {
  ScrollPosition? _position;
  var _distance = 0.0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _position?.removeListener(_measure);
    _position = Scrollable.maybeOf(context)?.position?..addListener(_measure);
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  @override
  void dispose() {
    _position?.removeListener(_measure);
    super.dispose();
  }

  void _measure() {
    if (!mounted) return;
    final box = context.findRenderObject();
    final view = Scrollable.maybeOf(context)?.context.findRenderObject();
    if (box is! RenderBox || view is! RenderBox || !box.hasSize) return;
    final center = box.localToGlobal(
      box.size.center(Offset.zero),
      ancestor: view,
    );
    final half = view.size.height / 2;
    // 가운데 근처는 그대로 두고, 가장자리로 갈수록 줄입니다.
    final t = (((center.dy - half).abs() - half * 0.35) / (half * 0.75)).clamp(
      0.0,
      1.0,
    );
    if ((t - _distance).abs() > 0.01) setState(() => _distance = t);
  }

  @override
  Widget build(BuildContext context) {
    return Transform.scale(
      scale: 1 - 0.05 * _distance,
      child: Opacity(opacity: 1 - 0.45 * _distance, child: widget.child),
    );
  }
}

/// 자리는 [_overlap]만큼 덜 차지해 다음 카드가 겹쳐 올라오게 합니다.
class _Tuck extends SingleChildRenderObjectWidget {
  const _Tuck({super.key, required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderTuck();
}

class _RenderTuck extends RenderProxyBox {
  @override
  void performLayout() {
    child!.layout(constraints, parentUsesSize: true);
    size = Size(child!.size.width, child!.size.height - _overlap);
  }
}
