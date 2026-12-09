import 'package:flutter/material.dart';

import 'widgets.dart';

/// 3줄 요약: 흰 카드(모서리 14, 그림자), 위쪽 민트 알약 라벨, 줄 사이 선.
/// [compact]는 숏츠용(조금 작게)입니다. 번호 표시는 쓰지 않습니다.
class SummaryBlock extends StatelessWidget {
  const SummaryBlock(this.lines, {super.key, this.compact = false});

  final List<String> lines;
  final bool compact;

  static const _textColor = Color(0xFF243B41);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: compact
          ? const EdgeInsets.symmetric(horizontal: 12, vertical: 10)
          : const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Pill('3줄 요약', size: 11),
          for (final (i, line) in lines.indexed) ...[
            if (i > 0)
              Divider(height: compact ? 13 : 17, color: AppColors.line)
            else
              SizedBox(height: compact ? 8 : 10),
            Text(
              line,
              style: ts(compact ? 12.5 : 13, color: _textColor, height: 1.55),
            ),
          ],
        ],
      ),
    );
  }
}
