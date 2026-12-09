/// 카드를 한 줄씩 보여 주는 목록 줄.
library;

import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../shared/card_actions.dart';
import '../../shared/widgets.dart';

/// 좋아요 순위 줄. 높이 56 고정.
class RankRow extends StatelessWidget {
  const RankRow({super.key, required this.rank, required this.card});

  final int rank;
  final TriviaCard card;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => openCard(context, card.id),
      child: SizedBox(
        height: 56,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              SizedBox(
                width: 24,
                child: Text(
                  '$rank',
                  textAlign: TextAlign.center,
                  style: ts(
                    16,
                    weight: FontWeight.w900,
                    color: AppColors.mintDark,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      keepAll(card.title),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ts(13, weight: FontWeight.w700),
                    ),
                    Text(
                      card.categoryLine,
                      maxLines: 1,
                      style: ts(10, color: AppColors.secondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Stat.likes(card.likes),
            ],
          ),
        ),
      ),
    );
  }
}

/// 새로 올라온 카드의 촘촘한 줄. 높이 40.
class CompactRow extends StatelessWidget {
  const CompactRow(this.card, {super.key});

  final TriviaCard card;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => openCard(context, card.id),
      child: SizedBox(
        height: 40,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              SizedBox(
                width: 30,
                child: Text(
                  card.category,
                  style: ts(10, color: AppColors.secondary),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  keepAll(card.title),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(12.5, weight: FontWeight.w500),
                ),
              ),
              if (card.newLabel != null) ...[
                const SizedBox(width: 10),
                Text(
                  card.newLabel!,
                  style: ts(9.5, color: AppColors.secondary),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// 제목과 한 줄 설명이 있는 줄(더보기, 검색 결과).
class DescribedRow extends StatelessWidget {
  const DescribedRow(this.card, {super.key});

  final TriviaCard card;

  @override
  Widget build(BuildContext context) {
    return ListRow(
      title: card.title,
      subtitle: '${card.categoryLine} · ${card.oneLine}',
      onTap: () => openCard(context, card.id),
    );
  }
}
