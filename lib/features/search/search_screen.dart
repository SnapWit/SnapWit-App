import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../data/sample_data.dart';
import '../../shared/search_pill.dart';
import '../../shared/widgets.dart';
import '../../state/app_state.dart';
import '../home/card_lists.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _search(String term) {
    setState(() => _query.text = term);
    _remember(term);
  }

  void _remember(String term) {
    if (term.trim().isNotEmpty) {
      ref.read(recentSearchProvider.notifier).add(term.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final term = _query.text.trim().toLowerCase();
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 14,
        title: SearchPill(
          controller: _query,
          autofocus: true,
          onChanged: (_) => setState(() {}),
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
      body: term.isEmpty ? _start() : _results(term),
    );
  }

  Widget _results(String term) {
    final found = [
      ...cards.where(
        (c) => [
          c.title,
          c.categoryLine,
          c.preview,
          c.keyword ?? '',
        ].any((t) => t.toLowerCase().contains(term)),
      ),
    ];
    if (found.isEmpty) {
      return const SingleChildScrollView(
        child: EmptyNote(
          '검색 결과가 없어요',
          message: '다른 낱말로 찾아 보세요.',
          icon: AppIcons.search,
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        ListCard(children: [for (final c in found) DescribedRow(c)]),
      ],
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
                  ListRow(
                    title: t,
                    leading: const AppIcon(
                      AppIcons.clock,
                      size: 18,
                      color: AppColors.secondary,
                    ),
                    onTap: () => _search(t),
                    trailing: IconButton(
                      tooltip: '$t 삭제',
                      onPressed: () =>
                          ref.read(recentSearchProvider.notifier).remove(t),
                      icon: const AppIcon(
                        AppIcons.x,
                        size: 16,
                        color: AppColors.secondary,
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
                shadow: AppShadows.chip,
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
