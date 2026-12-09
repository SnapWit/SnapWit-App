import 'package:flutter/material.dart';

import 'widgets.dart';

/// 위아래 선 사이의 3줄 요약.
class SummaryBlock extends StatelessWidget {
  const SummaryBlock(
    this.lines, {
    super.key,
    this.size = 11.5,
    this.textColor = AppColors.summaryText,
    this.labelSize = 10,
    this.padding = const EdgeInsets.fromLTRB(0, 9, 0, 6),
  });

  final List<String> lines;
  final double size;
  final Color textColor;
  final double labelSize;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: const BoxDecoration(
        border: Border.symmetric(horizontal: BorderSide(color: AppColors.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text(
                line,
                style: ts(size, color: textColor, height: 1.55),
              ),
            ),
          const SizedBox(height: 3),
          Text(
            '3줄 요약',
            textAlign: TextAlign.right,
            style: ts(labelSize, color: AppColors.secondary),
          ),
        ],
      ),
    );
  }
}
