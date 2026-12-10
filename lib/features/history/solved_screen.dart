import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models.dart';
import '../../shared/card_actions.dart';
import '../../shared/sheets.dart';
import '../../shared/widgets.dart';
import '../../state/app_state.dart';
import 'date_header.dart';
import 'guest_record.dart';
import 'history_screen.dart';

class SolvedScreen extends ConsumerStatefulWidget {
  const SolvedScreen({super.key});

  @override
  ConsumerState<SolvedScreen> createState() => _SolvedScreenState();
}

class _SolvedScreenState extends ConsumerState<SolvedScreen> {
  var _filter = 0;
  final _open = <int>{};

  Future<void> _clear() async {
    final solved = ref.read(solvedProvider.notifier);
    final ok = await confirmSheet(
      context,
      title: '푼 문제를 모두 지울까요?',
      message: '지운 기록은 되돌릴 수 없어요.',
      confirm: '전체 삭제',
      danger: true,
    );
    if (ok) solved.clear();
  }

  void _remove(SolvedEntry entry) {
    final solved = ref.read(solvedProvider.notifier)..remove(entry);
    showUndo(context, '기록을 삭제했어요', () => solved.restore(entry));
  }

  @override
  Widget build(BuildContext context) {
    final loggedIn = ref.watch(sessionProvider).loggedIn;
    final entries = ref.watch(solvedProvider);
    final shown = entries.where((e) => _filter == 0 || !e.correct);
    final days = <String, List<SolvedEntry>>{};
    for (final e in shown) {
      days.putIfAbsent(dayLabel(e.at), () => []).add(e);
    }

    return Scaffold(
      appBar: SubBar(
        title: '푼 문제',
        actions: [
          if (loggedIn)
            MoreMenu(
              actions: [
                MenuAction('전체 삭제', _clear, icon: AppIcons.trash, danger: true),
              ],
            ),
        ],
      ),
      body: !loggedIn
          ? const GuestRecord()
          : ListView(
              padding: const EdgeInsets.only(top: 12, bottom: 20),
              children: [
                Inset(
                  child: Segmented(
                    options: const ['전체', '틀린 문제'],
                    selected: _filter,
                    onChanged: (i) => setState(() => _filter = i),
                  ),
                ),
                // 캔버스: 본문 간격 16 − 날짜 제목 위로 당김 12
                const SizedBox(height: 4),
                if (days.isEmpty)
                  EmptyNote(
                    _filter == 0 ? '아직 푼 문제가 없어요' : '틀린 문제가 없어요',
                    icon: AppIcons.check,
                  ),
                for (final day in days.entries) ...[
                  DateHeader(day.key, day.value.length),
                  // 하루치는 카드 한 장, 줄 사이는 1px 선(캔버스 .cardbox.list).
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
                    child: CardBox(
                      child: Column(
                        children: [
                          for (final (i, e) in day.value.indexed) ...[
                            if (i > 0)
                              const Divider(height: 1, color: AppColors.line),
                            _row(e),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
    );
  }

  Widget _row(SolvedEntry entry) {
    final open = _open.contains(entry.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () => setState(() {
            if (!_open.remove(entry.id)) _open.add(entry.id);
          }),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
              child: Row(
                children: [
                  ResultPill(entry.correct, tall: true),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      entry.question.title,
                      style: ts(13.5, weight: FontWeight.w700),
                    ),
                  ),
                  AppIcon(
                    open ? AppIcons.up : AppIcons.down,
                    size: 16,
                    color: AppColors.disabled,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (open) _SolvedDetail(entry, onRemove: () => _remove(entry)),
      ],
    );
  }
}

class _SolvedDetail extends StatelessWidget {
  const _SolvedDetail(this.entry, {required this.onRemove});

  final SolvedEntry entry;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final q = entry.question;
    const line = Border(top: BorderSide(color: AppColors.line));
    return Padding(
      // 캔버스 .rx: 바탕 흰색, 안쪽 0 14 14 / .rxb: #F6FAFA, 모서리 10, 테두리 없음
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFF6FAFA),
          borderRadius: BorderRadius.circular(10),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Section(
              '문제',
              child: Text(
                q.text,
                style: ts(12.5, weight: FontWeight.w700, height: 1.7),
              ),
            ),
            DecoratedBox(
              decoration: const BoxDecoration(border: line),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _Answer(
                        '내 답',
                        entry.myAnswer,
                        entry.correct
                            ? AppColors.correctBackground
                            : AppColors.wrongBackground,
                        entry.correct ? AppColors.correct : AppColors.wrong,
                      ),
                    ),
                    if (q.answer.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: _Answer(
                          '정답',
                          q.answer,
                          AppColors.correctBackground,
                          AppColors.correct,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (q.explanation.isNotEmpty)
              _Section(
                '해설',
                topLine: true,
                child: Text(
                  q.explanation,
                  style: ts(12.5, color: const Color(0xFF35505A), height: 1.7),
                ),
              ),
            DecoratedBox(
              decoration: const BoxDecoration(border: line),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    if (q.cardId != null)
                      InkWell(
                        onTap: () => openCard(context, q.cardId!),
                        child: Row(
                          children: [
                            Text(
                              '출처 카드 보기',
                              style: ts(
                                12,
                                weight: FontWeight.w700,
                                color: AppColors.mintDark,
                              ),
                            ),
                            const AppIcon(
                              AppIcons.right,
                              size: 13,
                              color: AppColors.mintDark,
                            ),
                          ],
                        ),
                      ),
                    const Spacer(),
                    InkWell(
                      onTap: onRemove,
                      child: Text(
                        '기록 삭제',
                        style: ts(
                          12,
                          weight: FontWeight.w700,
                          color: AppColors.wrong,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 캔버스 .rs: 안쪽 10/12, 작은 제목 10 w700 아래 4.
class _Section extends StatelessWidget {
  const _Section(this.label, {required this.child, this.topLine = false});

  final String label;
  final Widget child;
  final bool topLine;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      border: topLine
          ? const Border(top: BorderSide(color: AppColors.line))
          : null,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: ts(
            10,
            weight: FontWeight.w700,
            color: AppColors.secondary,
            spacing: 0.2,
          ),
        ),
        const SizedBox(height: 4),
        child,
      ],
    ),
  );
}

/// 캔버스 .ap: 모서리 6, 안쪽 6/10, 값 13 w700, 작은 제목 10.
class _Answer extends StatelessWidget {
  const _Answer(this.label, this.text, this.background, this.color);

  final String label;
  final String text;
  final Color background;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: ts(10, color: color.withValues(alpha: .85))),
        Text(
          text,
          style: ts(13, weight: FontWeight.w700, color: color),
        ),
      ],
    ),
  );
}
