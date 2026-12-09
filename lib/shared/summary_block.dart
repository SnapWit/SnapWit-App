import 'package:flutter/material.dart';

import 'widgets.dart';

/// 번호가 붙은 3줄 요약 상자. [compact]는 숏츠용(조금 작게)입니다.
class SummaryBlock extends StatelessWidget {
  const SummaryBlock(this.lines, {super.key, this.compact = false});

  final List<String> lines;
  final bool compact;

  /// 상자의 모양은 모두 여기에 둡니다(상세 / 숏츠).
  static const _background = Color(0xFFF1F8F6);
  static const _textColor = Color(0xFF243B41);

  @override
  Widget build(BuildContext context) {
    final badge = compact ? 16.0 : 18.0;
    final gap = compact ? 6.0 : 8.0;
    return Container(
      width: double.infinity,
      padding: compact
          ? const EdgeInsets.symmetric(horizontal: 12, vertical: 10)
          : const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '3줄 요약',
            style: ts(11, weight: FontWeight.w800, color: AppColors.mint),
          ),
          for (final (i, line) in lines.indexed)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? gap + 2 : gap),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    key: ValueKey('summary-badge-${i + 1}'),
                    width: badge,
                    height: badge,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: AppColors.mint,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${i + 1}',
                      style: ts(
                        compact ? 10 : 11,
                        weight: FontWeight.w800,
                        color: Colors.white,
                        height: 1,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      line,
                      style: ts(
                        compact ? 12.5 : 13,
                        color: _textColor,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
