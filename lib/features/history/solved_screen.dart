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
                    options: const ['전체', '틀린 문제만'],
                    selected: _filter,
                    onChanged: (i) => setState(() => _filter = i),
                  ),
                ),
                if (days.isEmpty)
                  EmptyNote(
                    _filter == 0 ? '아직 푼 문제가 없어요' : '틀린 문제가 없어요',
                    icon: AppIcons.check,
                  ),
                for (final day in days.entries) ...[
                  DateHeader(day.key, day.value.length),
                  for (final e in day.value)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                      child: CardBox(radius: 14, child: _row(e)),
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
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              child: Row(
                children: [
                  ResultPill(entry.correct),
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
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: const BoxDecoration(
        color: Color(0xFFF6FAFA),
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Box('문제', q.text),
          const SizedBox(height: 8),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _Box(
                    '내 답',
                    entry.myAnswer,
                    background: entry.correct
                        ? AppColors.correctBackground
                        : AppColors.wrongBackground,
                    color: entry.correct ? AppColors.correct : AppColors.wrong,
                  ),
                ),
                if (q.answer.isNotEmpty) const SizedBox(width: 8),
                if (q.answer.isNotEmpty)
                  Expanded(
                    child: _Box(
                      '정답',
                      q.answer,
                      background: AppColors.correctBackground,
                      color: AppColors.correct,
                    ),
                  ),
              ],
            ),
          ),
          if (q.explanation.isNotEmpty) ...[
            const SizedBox(height: 8),
            _Box('해설', q.explanation),
          ],
          Row(
            children: [
              if (q.cardId != null)
                TextButton(
                  onPressed: () => openCard(context, q.cardId!),
                  child: Text(
                    '출처 카드 보기',
                    style: ts(
                      12,
                      weight: FontWeight.w700,
                      color: AppColors.mintDark,
                    ),
                  ),
                ),
              const Spacer(),
              TextButton(
                onPressed: onRemove,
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
        ],
      ),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box(
    this.label,
    this.text, {
    this.background = AppColors.card,
    this.color = AppColors.ink,
  });

  final String label;
  final String text;
  final Color background;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: ts(10.5, color: AppColors.secondary)),
          Text(text, style: ts(12.5, color: color, height: 1.6)),
        ],
      ),
    );
  }
}
