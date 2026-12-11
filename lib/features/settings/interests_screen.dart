import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/sample_data.dart';
import '../../shared/widgets.dart';
import '../../state/app_state.dart';

const _perPage = 12;

/// 관심 분야 28개를 골라 적용합니다.
class InterestsScreen extends ConsumerStatefulWidget {
  const InterestsScreen({super.key});

  @override
  ConsumerState<InterestsScreen> createState() => _InterestsScreenState();
}

class _InterestsScreenState extends ConsumerState<InterestsScreen> {
  late final _picked = [...ref.read(interestsProvider)];
  final _pages = PageController();
  var _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _toggle(String field) => setState(() {
    if (!_picked.remove(field)) _picked.add(field);
  });

  @override
  Widget build(BuildContext context) {
    final pageCount = (allFields.length / _perPage).ceil();
    return Scaffold(
      backgroundColor: AppColors.card,
      appBar: const SubBar(title: '관심 분야', close: true),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 14),
        children: [
          Inset(
            child: Row(
              children: [
                Text('내 관심 분야', style: ts(14, weight: FontWeight.w700)),
                const SizedBox(width: 8),
                Pill('${_picked.length}개', size: 11),
                const Spacer(),
                TextButton(
                  onPressed: _picked.isEmpty
                      ? null
                      : () => setState(_picked.clear),
                  child: Text(
                    '전체 해제',
                    style: ts(13, color: AppColors.secondary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Inset(
            child: _picked.isEmpty
                ? Text(
                    '아래에서 분야를 골라 주세요',
                    style: ts(12, color: AppColors.secondary),
                  )
                : Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final f in _picked)
                        CardBox(
                          radius: 999,
                          shadow: AppShadows.chip,
                          onTap: () => _toggle(f),
                          padding: const EdgeInsets.fromLTRB(14, 7, 10, 7),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(f, style: ts(12.5, weight: FontWeight.w500)),
                              const SizedBox(width: 6),
                              const AppIcon(
                                AppIcons.x,
                                size: 14,
                                color: AppColors.meta,
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: 22),
          Inset(
            child: Row(
              children: [
                Text('분야 추가', style: ts(14, weight: FontWeight.w700)),
                const Spacer(),
                Text(
                  '옆으로 넘겨서 골라요',
                  style: ts(11.5, color: AppColors.secondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 48 * 4 + 8 * 3,
            child: PageView(
              controller: _pages,
              onPageChanged: (i) => setState(() => _page = i),
              children: [
                for (var p = 0; p < pageCount; p++)
                  GridView(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          mainAxisExtent: 48,
                        ),
                    children: [
                      for (final f
                          in allFields.skip(p * _perPage).take(_perPage))
                        _Tile(f, _picked.contains(f), () => _toggle(f)),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var p = 0; p < pageCount; p++)
                Container(
                  width: p == _page ? 18 : 6,
                  height: 6,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: p == _page ? AppColors.mint : AppColors.barLine,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: BottomBar(
        child: AppButton(
          '적용 (${_picked.length})',
          onPressed: () async {
            final router = GoRouter.of(context);
            final notifier = ref.read(interestsProvider.notifier);
            final ok = await notifier.apply(_picked);
            if (!context.mounted) return;
            if (!ok) {
              showToast(context, notifier.lastError ?? '서버에 저장하지 못했어요');
            }
            router.pop();
          },
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile(this.label, this.on, this.onTap);

  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: on,
      child: CardBox(
        color: on ? AppColors.mintBackground : AppColors.card,
        borderColor: on ? AppColors.mint : AppColors.line,
        shadow: const [],
        onTap: onTap,
        child: Center(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: ts(
              12.5,
              weight: on ? FontWeight.w700 : FontWeight.w400,
              color: on ? AppColors.mintDark : AppColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}
