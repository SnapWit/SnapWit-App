import 'package:flutter/material.dart';

import '../../data/sample_data.dart';
import '../../shared/widgets.dart';
import 'card_lists.dart';

/// 지금 화제, 새로 올라온의 더보기 목록.
class CardListScreen extends StatelessWidget {
  const CardListScreen({super.key, required this.fresh});

  final bool fresh;

  @override
  Widget build(BuildContext context) {
    final ids = fresh ? [3, 4, 5, 6, 7] : [2, 0, 1, 5];
    return Scaffold(
      appBar: SubBar(title: fresh ? '새로 올라온' : '지금 화제'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
        children: [
          Text(
            fresh
                ? '방금 정리된 카드부터 보여 줘요.'
                : '최근 이슈를 AI가 분석해 고른 주제예요. 이미 정리한 카드가 있으면 그 카드를 보여 줘요.',
            style: ts(11.5, color: AppColors.secondary, height: 1.6),
          ),
          const SizedBox(height: 12),
          ListCard(
            children: [for (final id in ids) DescribedRow(cardById(id))],
          ),
        ],
      ),
    );
  }
}
