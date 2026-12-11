import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../shared/card_actions.dart';
import '../../shared/card_image.dart';
import '../../shared/markdown_body.dart';
import '../../shared/summary_block.dart';
import '../../shared/widgets.dart';

/// 숏츠 카드 한 장: 가운데는 스크롤, 아래 줄은 고정.
class ShortCard extends StatelessWidget {
  const ShortCard({super.key, required this.card, required this.onSources});

  final TriviaCard card;
  final VoidCallback onSources;

  @override
  Widget build(BuildContext context) {
    final keyword = card.keyword == null ? '' : ' · #${card.keyword}';
    return CardBox(
      radius: AppDimens.shortsCardRadius,
      borderColor: const Color(0xFFCAD6D8),
      shadow: AppShadows.shortCard,
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (bounds) => LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: const [Colors.black, Colors.black, Colors.transparent],
                stops: [0, 1 - 30 / bounds.height, 1],
              ).createShader(bounds),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(0, 2, 6, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 대표 그림은 본문과 함께 스크롤됩니다(그림이 없으면 자리를 비우지 않음).
                    if (card.imageUrl != null) ...[
                      CardImage(
                        card,
                        height: 168,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      if (card.imageCredit != null)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: CardImageCredit(
                            card.imageCredit!,
                            padding: const EdgeInsets.fromLTRB(2, 5, 2, 0),
                            color: CardImageCredit.heroColor,
                            weight: FontWeight.w500,
                            camera: true,
                          ),
                        ),
                      const SizedBox(height: 12),
                    ],
                    Text(
                      keepAll(card.title),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: ts(
                        29,
                        weight: FontWeight.w800,
                        height: 1.28,
                        spacing: -0.58,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${card.categoryLine}$keyword',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: ts(
                        11,
                        weight: FontWeight.w700,
                        height: 16 / 11,
                        color: AppColors.mintDark,
                      ),
                    ),
                    const SizedBox(height: 14),
                    SummaryBlock(card.summary),
                    const SizedBox(height: 14),
                    MarkdownBody(card.shortBodyText, compact: true),
                    // 포인트 상자: 실선 1px, 모서리 6, 카드 그림자.
                    CardBox(
                      borderColor: AppColors.dashed,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 9,
                      ),
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '포인트 ',
                              style: ts(
                                13,
                                weight: FontWeight.w700,
                                color: AppColors.mintDark,
                              ),
                            ),
                            TextSpan(text: card.point),
                          ],
                        ),
                        style: ts(13, height: 1.6),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                _SourcePill(card.sources, card.photoCredits.length, onSources),
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    onTap: () => openCard(context, card.id),
                    child: SizedBox(
                      height: 30,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '상세 보기',
                            style: ts(12, color: AppColors.secondary),
                          ),
                          const SizedBox(width: 2),
                          const AppIcon(
                            AppIcons.up,
                            size: 14,
                            color: AppColors.secondary,
                          ),
                        ],
                      ),
                    ),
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

class _SourcePill extends StatelessWidget {
  const _SourcePill(this.sources, this.photos, this.onTap);

  final List<CardSource> sources;

  /// 사진 출처 수.
  final int photos;
  final VoidCallback onTap;

  static const _colors = [Color(0xFFCFF1E4), Color(0xFFD3F2F8), AppColors.line];

  @override
  Widget build(BuildContext context) {
    return CardBox(
      radius: 999,
      height: 34,
      shadow: AppShadows.softChip,
      onTap: onTap,
      padding: const EdgeInsets.only(left: 6, right: 13),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 목록 카드에는 출처가 없어, 그때는 개수 없이 '출처'만 보여 줍니다.
          if (sources.isEmpty)
            const SizedBox(width: 7)
          else ...[
            SizedBox(
              width: 22 + 15.0 * (sources.length - 1),
              height: 22,
              child: Stack(
                children: [
                  for (final (i, s) in sources.indexed)
                    Positioned(
                      left: 15.0 * i,
                      child: Container(
                        width: 22,
                        height: 22,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _colors[i % _colors.length],
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: Text(
                          s.initial,
                          style: ts(9, weight: FontWeight.w700, height: 1),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
          ],
          Text(
            sources.isEmpty
                ? '출처'
                : '출처 ${sources.length}${photos > 0 ? ' · 사진 $photos' : ''}',
            style: ts(12),
          ),
        ],
      ),
    );
  }
}
