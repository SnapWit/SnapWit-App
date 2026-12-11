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
  void initState() {
    super.initState();
    // 열 때마다 서버의 출처 목록을 다시 받습니다(손님도 목록은 받을 수 있습니다).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(sourcesProvider.notifier).load();
    });
  }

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

  Future<void> _pickSheet(
    List<SourceSite> candidates,
    SourceZone zone,
    String label,
  ) async {
    final picked = await showModalBottomSheet<Set<String>>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      barrierColor: const Color(0x7312343B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
      ),
      builder: (_) => _SourcePickSheet(label, candidates),
    );
    if (picked == null || !mounted) return;
    final notifier = ref.read(sourcesProvider.notifier);
    for (final domain in picked) {
      notifier.assign(domain, zone);
    }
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
          InkWell(
            onTap: candidates.isEmpty
                ? () => showToast(context, '담을 수 있는 사이트가 없어요')
                : () => _pickSheet(candidates, zone, label),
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
                zone == SourceZone.recommended
                    ? '비어 있어요. 사이트 목록에서 추가해 주세요.'
                    : '아직 담은 사이트가 없어요',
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

/// 캔버스 시트: 위 모서리 14, 안쪽 8/16/20, 간격 10, 그립 36×4, 제목 15 w900.
class _SourcePickSheet extends StatefulWidget {
  const _SourcePickSheet(this.label, this.candidates);

  final String label;
  final List<SourceSite> candidates;

  @override
  State<_SourcePickSheet> createState() => _SourcePickSheetState();
}

class _SourcePickSheetState extends State<_SourcePickSheet> {
  final _picked = <String>{};

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '${widget.label}에 담을 사이트',
              style: ts(15, weight: FontWeight.w900),
            ),
            const SizedBox(height: 10),
            Container(
              constraints: const BoxConstraints(maxHeight: 190),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.line),
                borderRadius: BorderRadius.circular(8),
              ),
              clipBehavior: Clip.antiAlias,
              child: Material(
                color: AppColors.card,
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: widget.candidates.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 1, color: AppColors.line),
                  itemBuilder: (_, i) {
                    final site = widget.candidates[i];
                    final on = _picked.contains(site.domain);
                    return InkWell(
                      onTap: () => setState(() {
                        if (!_picked.remove(site.domain)) {
                          _picked.add(site.domain);
                        }
                      }),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    site.name,
                                    style: ts(13, weight: FontWeight.w500),
                                  ),
                                  Text(
                                    site.domain,
                                    style: ts(10, color: AppColors.secondary),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                color: on ? AppColors.mint : AppColors.card,
                                border: Border.all(
                                  color: on
                                      ? AppColors.mint
                                      : const Color(0xFFB9C7C9),
                                  width: 1.5,
                                ),
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: on
                                  ? const Icon(
                                      Icons.check,
                                      size: 14,
                                      color: Colors.white,
                                    )
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    '취소',
                    kind: ButtonKind.outline,
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppButton(
                    _picked.isEmpty ? '추가' : '추가 (${_picked.length})',
                    onPressed: _picked.isEmpty
                        ? null
                        : () => Navigator.pop(context, _picked),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
