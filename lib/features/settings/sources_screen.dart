import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models.dart';
import '../../shared/widgets.dart';
import '../../state/app_state.dart';

class SourcesScreen extends ConsumerStatefulWidget {
  const SourcesScreen({super.key});

  @override
  ConsumerState<SourcesScreen> createState() => _SourcesScreenState();
}

class _SourcesScreenState extends ConsumerState<SourcesScreen> {
  final _domain = TextEditingController();

  @override
  void dispose() {
    _domain.dispose();
    super.dispose();
  }

  void _add() {
    final error = ref.read(sourcesProvider.notifier).addSite(_domain.text);
    if (error != null) {
      showToast(context, error);
      return;
    }
    _domain.clear();
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final sources = ref.watch(sourcesProvider);
    final note = ts(11.5, color: AppColors.secondary, height: 1.7);
    final bold = ts(11.5, weight: FontWeight.w700, height: 1.7);

    return Scaffold(
      appBar: const SubBar(title: '출처 설정'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 16, 14, 20),
        children: [
          Text.rich(
            TextSpan(
              children: [
                const TextSpan(text: '카드를 만들 때 참고할 사이트를 정해요. '),
                TextSpan(text: '필수', style: bold),
                const TextSpan(text: '는 꼭 참고하고, '),
                TextSpan(text: '권유', style: bold),
                const TextSpan(text: '는 가능하면 참고해요. 사이트는 아래 목록에서 골라 담아요.'),
              ],
            ),
            style: note,
          ),
          // 캔버스: 안내 글 아래 여백 -8, 구역 간격 32 → 24
          const SizedBox(height: AppDimens.zoneGap - 8),
          ..._zone(sources, SourceZone.required, '필수'),
          const SizedBox(height: AppDimens.zoneGap),
          ..._zone(sources, SourceZone.recommended, '권유'),
          const SizedBox(height: AppDimens.zoneGap),
          const SectionHeader('사이트 목록', gap: AppDimens.titleToContent),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 42,
                  child: TextField(
                    controller: _domain,
                    keyboardType: TextInputType.url,
                    autocorrect: false,
                    onSubmitted: (_) => _add(),
                    style: ts(13),
                    decoration: const InputDecoration(
                      hintText: '도메인 입력 (예: example.com)',
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              SizedBox(
                width: 60,
                child: AppButton('추가', height: 42, onPressed: _add),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ListCard(
            children: [
              for (final s in sources.sites)
                _listed(s, sources.zones[s.domain]),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '직접 추가한 사이트는 검수 후 적용돼요. tistory 같은 블로그 플랫폼은 하위 주소까지 구분해서 넣어 주세요.',
            style: note,
          ),
        ],
      ),
    );
  }

  List<Widget> _zone(Sources sources, SourceZone zone, String label) {
    final inZone = sources.inZone(zone);
    final candidates = [
      ...sources.sites.where((s) => sources.zones[s.domain] != zone),
    ];
    final notifier = ref.read(sourcesProvider.notifier);
    return [
      Row(
        children: [
          Expanded(
            child: Text(label, style: ts(14, weight: FontWeight.w700)),
          ),
          MoreMenu(
            actions: [
              for (final s in candidates)
                MenuAction(s.name, () => notifier.assign(s.domain, zone)),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Text('+ 추가', style: ts(11.5, color: AppColors.secondary)),
            ),
          ),
        ],
      ),
      const SizedBox(height: AppDimens.titleToContent),
      ListCard(
        children: [
          if (inZone.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                '아직 담은 사이트가 없어요',
                style: ts(12, color: AppColors.secondary),
              ),
            ),
          for (final s in inZone)
            ListRow(
              title: s.name,
              subtitle: s.domain,
              trailing: _RowButton(
                AppIcons.x,
                '${s.name} 빼기',
                () => notifier.assign(s.domain, null),
              ),
            ),
        ],
      ),
    ];
  }

  Widget _listed(SourceSite site, SourceZone? zone) {
    return ListRow(
      title: site.name,
      subtitle: site.custom ? '${site.domain} · 내가 추가' : site.domain,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (zone == SourceZone.required)
            const Pill(
              '필수',
              size: 11,
              background: AppColors.soft,
              color: AppColors.secondary,
            ),
          if (zone == SourceZone.recommended) const Pill('권유', size: 11),
          if (site.custom)
            _RowButton(
              AppIcons.trash,
              '${site.name} 삭제',
              () => ref.read(sourcesProvider.notifier).deleteSite(site.domain),
            ),
        ],
      ),
    );
  }
}

/// 캔버스: 28×28 버튼, 아이콘 18, 오른쪽으로 8 밀어 줄 끝에 붙임.
class _RowButton extends StatelessWidget {
  const _RowButton(this.icon, this.label, this.onTap);

  final IconPath icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Transform.translate(
    offset: const Offset(8, 0),
    child: IconButton(
      tooltip: label,
      onPressed: onTap,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 28, height: 28),
      icon: AppIcon(icon, size: 18, color: AppColors.secondary),
    ),
  );
}
