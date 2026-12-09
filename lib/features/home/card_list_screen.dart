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
    Future<void> refresh() async {
      try {
        ref.invalidate(provider);
        await ref.read(provider.future);
      } catch (_) {
        // 실패하면 이전 화면이 그대로 남습니다.
      }
    }

    return Scaffold(
      appBar: SubBar(title: fresh ? '새로 올라온' : '지금 화제'),
      body: cards.when(
        skipError: true,
        loading: () => const Loading(),
        error: (_, _) => CenteredState(
          onRefresh: refresh,
          child: LoadFailed(onRetry: () => ref.invalidate(provider)),
        ),
        data: (list) => RefreshIndicator(
          onRefresh: refresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                sliver: SliverToBoxAdapter(
                  child: Text(
                    fresh
                        ? '방금 정리된 카드부터 보여 줘요.'
                        : '최근 이슈를 AI가 분석해 고른 주제예요. 이미 정리한 카드가 있으면 그 카드를 보여 줘요.',
                    style: ts(11.5, color: AppColors.secondary, height: 1.6),
                  ),
                ),
              ),
              if (list.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: EmptyNote('아직 카드가 없어요')),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 20),
                  sliver: SliverToBoxAdapter(
                    child: ListCard(
                      children: [for (final c in list) DescribedRow(c)],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
