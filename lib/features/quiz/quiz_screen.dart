import 'dart:ui' as ui;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../data/models.dart';
import '../../shared/card_actions.dart';
import '../../shared/load_failed.dart';
import '../../shared/widgets.dart';
import '../../state/app_state.dart';
import 'quiz_result.dart';

class QuizScreen extends ConsumerStatefulWidget {
  const QuizScreen({super.key});

  @override
  ConsumerState<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends ConsumerState<QuizScreen> {
  final _input = TextEditingController();

  /// 답한 직후 해설을 보는 중인지.
  var _explaining = false;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  /// 서버가 채점하는 동안 같은 답을 두 번 보내지 않습니다.
  var _sending = false;

  Future<void> _answer(String value) async {
    if (_explaining || _sending || value.trim().isEmpty) return;
    FocusScope.of(context).unfocus();
    _sending = true;
    final error = await ref.read(quizProvider.notifier).answer(value.trim());
    _sending = false;
    if (!mounted) return;
    if (error != null) {
      showToast(context, error);
      return;
    }
    setState(() => _explaining = true);
  }

  void _next() {
    _input.clear();
    setState(() => _explaining = false);
  }

  @override
  Widget build(BuildContext context) {
    final quiz = ref.watch(quizProvider);
    if (!quiz.loaded && !quiz.loading && !quiz.failed) {
      // 처음 열 때(또는 로그인·로그아웃으로 비워진 뒤) 오늘의 문제를 받습니다.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(quizProvider.notifier).load();
      });
    }
    if (!quiz.loaded && !quiz.failed) {
      return const Scaffold(body: Loading());
    }
    if (quiz.failed) {
      return Scaffold(
        body: LoadFailed(onRetry: () => ref.read(quizProvider.notifier).load()),
      );
    }
    final showResult = quiz.finished && !_explaining;
    final index = _explaining
        ? quiz.answers.length - 1
        : math.min(quiz.answers.length, quiz.questions.length - 1);
    final inRound = index - quiz.roundStart;
    final label = quiz.bonus ? '추가' : '오늘';

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        // 왼쪽 끝 닫기(X): 44×44, 앱바 왼쪽 padding 6. 누르면 홈 탭으로 갑니다.
        leadingWidth: 50,
        leading: Padding(
          padding: const EdgeInsets.only(left: 6),
          child: BarButton(
            AppIcons.x,
            label: '닫기',
            onTap: () => context.go(Routes.home),
          ),
        ),
        titleSpacing: 4,
        title: Row(
          children: [
            for (var i = 0; i < quiz.roundLength; i++) ...[
              if (i > 0) const SizedBox(width: 4),
              Expanded(
                child: Container(
                  height: 5,
                  decoration: BoxDecoration(
                    color: showResult || i < inRound
                        ? AppColors.mint
                        : i == inRound
                        ? AppColors.ink
                        : AppColors.line,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ],
            const SizedBox(width: 10),
            Pill(
              '$label ${showResult ? quiz.roundLength : inRound + 1}'
              '/${quiz.roundLength}',
              background: AppColors.mintBackground,
              color: AppColors.mintDark,
              borderColor: AppColors.mintLine,
              size: 11.5,
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
            ),
          ],
        ),
        actions: const [SizedBox(width: 10)],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: showResult
                  ? const QuizResult()
                  : LayoutBuilder(
                      builder: (context, box) => _question(
                        quiz,
                        index,
                        inRound,
                        // 낮은 화면에서는 문제 카드를 줄여 O/X가 잘리지 않게 합니다.
                        (box.maxHeight - 120).clamp(150.0, 280.0),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _question(Quiz quiz, int index, int inRound, double cardHeight) {
    final question = quiz.questions[index];
    final mine = _explaining ? quiz.answers[index] : null;
    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.all(14),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Pill(
                question.isOx ? 'O/X' : '단답형',
                size: 11,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
              ),
            ),
            const SizedBox(height: 14),
            CardBox(
              constraints: BoxConstraints(minHeight: cardHeight),
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${inRound + 1} / ${quiz.roundLength}',
                    style: ts(12, color: AppColors.secondary),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    keepAll(question.text),
                    style: ts(
                      25,
                      weight: FontWeight.w800,
                      height: 1.5,
                      spacing: -0.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (question.isOx)
              Row(
                children: [
                  _OxButton('O', question, mine, _answer),
                  const SizedBox(width: 12),
                  _OxButton('X', question, mine, _answer),
                ],
              )
            else
              _shortAnswer(question, mine),
          ],
        ),
        if (_explaining) ...[
          const Positioned.fill(child: ColoredBox(color: Color(0x6612343B))),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            top: 0,
            child: Align(
              alignment: Alignment.bottomCenter,
              // 디자인 .sheet: left/right/bottom 0. 화면 폭 전체이고 여백이 없습니다.
              child: _Explanation(
                // 문제를 풀 때마다 광고를 새로 불러옵니다.
                key: ValueKey('explanation-$index'),
                question: question,
                correct: quiz.correctAt(index),
                nextLabel: index == quiz.questions.length - 1
                    ? '결과 보기'
                    : '다음 문제',
                onNext: _next,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _shortAnswer(Question question, String? mine) {
    final answered = mine != null;
    final correct = answered && question.accepts(mine);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppDimens.cardRadius),
      borderSide: BorderSide(
        color: correct ? AppColors.correct : AppColors.wrong,
        width: 1.5,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _input,
          enabled: !answered,
          onChanged: (_) => setState(() {}),
          onSubmitted: _answer,
          style: ts(16),
          decoration: InputDecoration(
            hintText: '정답을 입력해 주세요',
            fillColor: !answered
                ? AppColors.card
                : correct
                ? AppColors.correctBackground
                : AppColors.wrongBackground,
            disabledBorder: answered ? border : null,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text('띄어쓰기는 상관없어요', style: ts(11.5, color: AppColors.secondary)),
        const SizedBox(height: 10),
        AppButton(
          '정답 확인',
          height: 46,
          onPressed: answered || _input.text.trim().isEmpty
              ? null
              : () => _answer(_input.text),
        ),
      ],
    );
  }
}

class _OxButton extends StatelessWidget {
  const _OxButton(this.value, this.question, this.mine, this.onAnswer);

  final String value;
  final Question question;
  final String? mine;
  final ValueChanged<String> onAnswer;

  @override
  Widget build(BuildContext context) {
    final answered = mine != null;
    // 답한 뒤에는 정답 칸만 초록으로 표시합니다.
    final isAnswer = answered && question.answer == value;
    final (background, line, text) = isAnswer
        ? (AppColors.correctBackground, AppColors.correct, AppColors.correct)
        : value == 'O'
        ? (AppColors.mintBackground, AppColors.mint, AppColors.mintDark)
        : (const Color(0xFFFDECEE), AppColors.like, AppColors.wrong);
    return Expanded(
      child: Opacity(
        opacity: answered && !isAnswer ? 0.5 : 1,
        child: CardBox(
          height: 140,
          color: background,
          borderColor: line,
          // 그림자도 카드 색을 따라갑니다: O 민트, X 분홍, 정답 초록, 고른 오답 빨강.
          shadow: AppShadows.choiceTinted(
            isAnswer
                ? const Color(0xFF1E9E5A)
                : answered && mine == value
                ? const Color(0xFFE5484D)
                : value == 'O'
                ? const Color(0xFF34C38F)
                : const Color(0xFFF0506E),
          ),
          onTap: answered ? null : () => onAnswer(value),
          child: Stack(
            children: [
              Center(
                child: Text(
                  value,
                  style: ts(48, weight: FontWeight.w900, color: text),
                ),
              ),
              if (isAnswer)
                Positioned(
                  right: 8,
                  top: 7,
                  child: Row(
                    children: [
                      AppIcon(AppIcons.check, size: 13, color: text),
                      const SizedBox(width: 2),
                      Text(
                        '정답',
                        style: ts(10.5, weight: FontWeight.w700, color: text),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 답한 뒤 아래에서 올라오는 해설.
class _Explanation extends StatelessWidget {
  const _Explanation({
    super.key,
    required this.question,
    required this.correct,
    required this.nextLabel,
    required this.onNext,
  });

  final Question question;
  final bool correct;
  final String nextLabel;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final color = correct ? AppColors.correct : AppColors.wrong;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1, end: 0),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      builder: (context, t, child) =>
          FractionalTranslation(translation: Offset(0, t), child: child),
      // 캔버스 .sheet: 흰 바탕, 위 모서리 8, 위 1px 선, 위로 퍼지는 그림자.
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppDimens.sheetRadius),
          ),
          border: Border(top: BorderSide(color: AppColors.barLine)),
          boxShadow: [
            BoxShadow(
              color: Color(0x3812343B),
              offset: Offset(0, -10),
              blurRadius: 30,
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          height: 28,
                          padding: const EdgeInsets.fromLTRB(9, 0, 12, 0),
                          decoration: BoxDecoration(
                            color: correct
                                ? AppColors.correctBackground
                                : AppColors.wrongBackground,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            children: [
                              AppIcon(
                                correct ? AppIcons.check : AppIcons.x,
                                size: 15,
                                color: color,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                correct ? '정답' : '오답',
                                style: ts(
                                  12.5,
                                  weight: FontWeight.w700,
                                  color: color,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '정답: ${question.answer}',
                            style: ts(15, weight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Divider(),
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        question.explanation,
                        style: ts(12.5, color: AppColors.bodyText, height: 1.7),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        if (question.cardId != null)
                          InkWell(
                            onTap: () => openCard(context, question.cardId!),
                            child: SizedBox(
                              height: 36,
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
                                    size: 14,
                                    color: AppColors.mintDark,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        const Spacer(),
                        SizedBox(
                          width: 120,
                          child: AppButton(
                            nextLabel,
                            height: 36,
                            onPressed: onNext,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // 적응형 광고는 해설 맨 아래("다음 문제" 줄 밑)에, 시트 좌우·아래 끝까지 꽉 차게 둡니다.
              const SizedBox(height: 16),
              const _SheetAd(),
            ],
          ),
        ),
      ),
    );
  }
}

/// 해설 시트 아래 적응형 광고: 화면 전체 폭 × 140, 위쪽에만 점선, 줄무늬 바탕.
class _SheetAd extends StatelessWidget {
  const _SheetAd();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _SheetAdPainter(),
      child: SizedBox(
        height: 140,
        width: double.infinity,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '광고 · 적응형 (가로 맞춤)',
              style: ts(
                12,
                weight: FontWeight.w700,
                color: AppColors.secondary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '가로는 화면 폭에 맞고 높이는 광고에 따라 달라져요',
              style: ts(12, color: AppColors.secondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetAdPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // 캔버스: repeating-linear-gradient(135deg, #F7F9F9 0 10px, #F2F6F6 10px 20px)
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          const Offset(14.142, 14.142),
          const [
            Color(0xFFF7F9F9),
            Color(0xFFF7F9F9),
            Color(0xFFF2F6F6),
            Color(0xFFF2F6F6),
          ],
          const [0, 0.5, 0.5, 1],
          TileMode.repeated,
        ),
    );
    final line = Paint()
      ..color = const Color(0xFF9AA9AE)
      ..strokeWidth = 0.67;
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, 0.33), Offset(x + 4, 0.33), line);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
