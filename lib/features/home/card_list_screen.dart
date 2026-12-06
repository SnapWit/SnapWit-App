import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/load_failed.dart';
import '../../shared/widgets.dart';
import '../../state/api_providers.dart';
import 'card_lists.dart';

/// 지금 화제, 새로 올라온의 더보기 목록.
class CardListScreen extends ConsumerWidget {
  const CardListScreen({super.key, required this.fresh});

  final bool fresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = fresh ? newCardsProvider : trendingProvider;
    final cards = ref.watch(provider);
    return Scaffold(
      appBar: SubBar(title: fresh ? '새로 올라온' : '지금 화제'),
      body: cards.when(
        loading: () => const Loading(),
        error: (_, _) => LoadFailed(onRetry: () => ref.invalidate(provider)),
        data: (list) => ListView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
          children: [
            Text(
              fresh
                  ? '방금 정리된 카드부터 보여 줘요.'
                  : '최근 이슈를 AI가 분석해 고른 주제예요. 이미 정리한 카드가 있으면 그 카드를 보여 줘요.',
              style: ts(11.5, color: AppColors.secondary, height: 1.6),
            ),
            const SizedBox(height: 12),
            if (list.isEmpty)
              const EmptyNote('아직 카드가 없어요')
            else
              ListCard(children: [for (final c in list) DescribedRow(c)]),
          ],
        ),
      ),
    );
  }
}
