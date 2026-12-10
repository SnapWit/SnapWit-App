import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../shared/load_failed.dart';
import '../../shared/search_pill.dart';
import '../../shared/widgets.dart';
import '../../state/api_providers.dart';
import '../../state/app_state.dart';
import '../home/card_lists.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _query = TextEditingController();

  /// 타자를 칠 때마다 서버를 부르지 않도록, 잠시 멈추면 이 낱말로 찾습니다.
  Timer? _wait;
  var _term = '';

  void _typed() {
    _wait?.cancel();
    _wait = Timer(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _term = _query.text.trim());
    });
    setState(() {});
  }

  @override
  void dispose() {
    _wait?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _search(String term) {
    setState(() {
      _query.text = term;
      _term = term.trim();
    });
    _remember(term);
  }

  void _remember(String term) {
    if (term.trim().isNotEmpty) {
      ref.read(recentSearchProvider.notifier).add(term.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final typed = _query.text.trim();
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 14,
        title: SearchPill(
          controller: _query,
          autofocus: true,
          onChanged: (_) => _typed(),
          onSubmitted: _remember,
        ),
        actions: [
          TextButton(
            onPressed: () => context.pop(),
            child: Text('취소', style: ts(13, color: AppColors.secondary)),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: typed.isEmpty
                ? _start()
                : _results(_term.isEmpty ? typed : _term),
          ),
          // 큰 배너는 화면 맨 아래에 고정하고, 아래 여백은 20입니다.
          const Padding(
            padding: EdgeInsets.fromLTRB(14, 8, 14, 20),
            child: AdSlot.banner(),
          ),
        ],
      ),
    );
  }

  Future<void> _reload(String term) async {
    try {
      ref.invalidate(searchResultsProvider(term));
      await ref.read(searchResultsProvider(term).future);
    } catch (_) {
      // 실패하면 이전 화면이 그대로 남습니다.
    }
  }

  Widget _results(String term) {
    final result = ref.watch(searchResultsProvider(term));
    final found = result.value;
    if (found == null) {
      return result.hasError
          ? CenteredState(
              onRefresh: () => _reload(term),
              child: LoadFailed(
                onRetry: () => ref.invalidate(searchResultsProvider(term)),
              ),
            )
          : const Loading();
    }
    if (found.isEmpty) {
      return CenteredState(
        onRefresh: () => _reload(term),
        child: const EmptyNote(
          '검색 결과가 없어요',
          message: '다른 낱말로 찾아 보세요.',
          icon: AppIcons.search,
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: () => _reload(term),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(14),
        children: [
          ListCard(children: [for (final c in found) DescribedRow(c)]),
        ],
      ),
    );
  }

  Widget _start() {
    final recent = ref.watch(recentSearchProvider);
    return ListView(
      padding: const EdgeInsets.only(bottom: 20),
      children: [
        if (recent.isNotEmpty)
          Material(
            color: AppColors.card,
            elevation: 1,
            shadowColor: const Color(0x4012343B),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
                  child: SectionHeader(
                    '최근 검색',
                    action: '전체 삭제',
                    actionIcon: null,
                    onAction: ref.read(recentSearchProvider.notifier).clear,
                  ),
                ),
                for (final (i, t) in recent.indexed) ...[
                  if (i > 0) const Divider(),
                  InkWell(
                    onTap: () => _search(t),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      child: Row(
                        children: [
                          const AppIcon(
                            AppIcons.clock,
                            size: 18,
                            color: AppColors.secondary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Text(
                                t,
                                style: ts(13.5, weight: FontWeight.w500),
                              ),
                            ),
                          ),
                          // 지우기 버튼은 캔버스 기준 32×32입니다.
                          SizedBox(
                            width: 32,
                            height: 32,
                            child: IconButton(
                              tooltip: '$t 삭제',
                              padding: EdgeInsets.zero,
                              onPressed: () => ref
                                  .read(recentSearchProvider.notifier)
                                  .remove(t),
                              icon: const AppIcon(
                                AppIcons.x,
                                size: 16,
                                color: AppColors.secondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        const SizedBox(height: AppDimens.sectionGap),
        Inset(
          child: SectionHeader(
            '분야로 찾기',
            action: '전체 분야',
            onAction: () => context.push(Routes.interests),
          ),
        ),
        GridView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            mainAxisExtent: 44,
          ),
          children: [
            for (final f in ['과학', '역사', '예술', '동물', '음식', '건축'])
              CardBox(
                shadow: AppShadows.chipRaised,
                borderColor: const Color(0xFFD4DEE0),
                onTap: () => _search(f),
                child: Center(child: Text(f, style: ts(12.5))),
              ),
          ],
        ),
        const SizedBox(height: AppDimens.sectionGap),
        const Inset(child: SectionHeader('추천 검색어')),
        Inset(
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in ['문어', '꿀', '에펠탑', '번개', '모나리자'])
                ChoicePill(t, onTap: () => _search(t)),
            ],
          ),
        ),
      ],
    );
  }
}
