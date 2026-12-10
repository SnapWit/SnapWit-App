import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../shared/widgets.dart';
import '../../state/app_state.dart';

/// 한 묶음을 다 푼 뒤의 결과와 틀린 문제 복습.
class QuizResult extends ConsumerStatefulWidget {
  const QuizResult({super.key});

  @override
  ConsumerState<QuizResult> createState() => _QuizResultState();
}

class _QuizResultState extends ConsumerState<QuizResult> {
  final _open = <int>{};

  Future<void> _reward() async {
    // 보상형 광고(AdMob)는 아직 연결하지 않아 바로 열어 줍니다.
    final error = await ref.read(quizProvider.notifier).unlockBonus();
    if (!mounted) return;
    showToast(context, error ?? '광고 자리예요. 10문제를 더 열었어요');
  }

  @override
  Widget build(BuildContext context) {
    final quiz = ref.watch(quizProvider);
    final round = [
      for (var i = quiz.roundStart; i < quiz.questions.length; i++) i,
    ];
    final wrong = [...round.where((i) => !quiz.correctAt(i))];
    final score = round.length - wrong.length;

    return LayoutBuilder(
      builder: (context, constraints) => ListView(
        padding: const EdgeInsets.all(14),
        children: [
          CardBox(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            child: Column(
              children: [
                const AppIcon(
                  AppIcons.trophy,
                  size: 30,
                  color: AppColors.bookmark,
                ),
                const SizedBox(height: 8),
                Text(
                  quiz.bonus ? '오늘 풀 수 있는 문제를 모두 풀었어요' : '오늘의 퀴즈를 마쳤어요',
                  textAlign: TextAlign.center,
                  style: ts(19, weight: FontWeight.w800, spacing: -0.38),
                ),
                const SizedBox(height: 8),
                Text(
                  '${round.length}문제 중 $score문제 정답',
                  style: ts(12, color: AppColors.secondary),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [for (final i in round) _Dot(quiz.correctAt(i))],
                ),
              ],
            ),
          ),
          if (!quiz.bonus) ...[
            const SizedBox(height: 12),
            _RewardButton(onTap: _reward),
          ],
          const SizedBox(height: 12),
          AppButton(
            '내일 다시 풀기',
            kind: ButtonKind.mintOutline,
            onPressed: () => context.pop(),
          ),
          const SizedBox(height: 12),
          CardBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                  child: Text(
                    '틀린 문제 다시 보기',
                    style: ts(13, weight: FontWeight.w700),
                  ),
                ),
                if (wrong.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                    child: Text(
                      '틀린 문제가 없어요',
                      style: ts(12, color: AppColors.secondary),
                    ),
                  )
                else
                  // 복습 목록은 길어지면 안에서 따로 넘깁니다.
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: constraints.maxHeight * 0.5,
                    ),
                    child: ListView(
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      children: [for (final i in wrong) _review(quiz, i)],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _review(Quiz quiz, int i) {
    final q = quiz.questions[i];
    final open = _open.contains(i);
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() {
              if (!_open.remove(i)) _open.add(i);
            }),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(q.title, style: ts(12.5, weight: FontWeight.w500)),
                        Text(
                          '내 답 ${quiz.answers[i]}',
                          style: ts(10.5, color: AppColors.wrong),
                        ),
                      ],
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
          if (open)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(q.text, style: ts(12.5, weight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(
                    '정답 ${q.answer}',
                    style: ts(
                      12,
                      weight: FontWeight.w700,
                      color: AppColors.correct,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    q.explanation,
                    style: ts(12, color: AppColors.bodyText, height: 1.55),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot(this.correct);

  final bool correct;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: 13,
      backgroundColor: correct
          ? AppColors.correctBackground
          : AppColors.wrongBackground,
      child: AppIcon(
        correct ? AppIcons.check : AppIcons.x,
        size: 14,
        color: correct ? AppColors.correct : AppColors.wrong,
      ),
    );
  }
}

class _RewardButton extends StatelessWidget {
  const _RewardButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return DashedBox(
      child: Material(
        color: AppColors.soft,
        borderRadius: BorderRadius.circular(AppDimens.cardRadius),
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 56,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const AppIcon(AppIcons.playCircle, color: AppColors.mintDark),
                const SizedBox(width: 8),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '광고 보고 10문제 더 풀기',
                      style: ts(13.5, weight: FontWeight.w700),
                    ),
                    Text('보상형 광고', style: ts(11, color: AppColors.secondary)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
