import 'package:flutter/material.dart';

import 'widgets.dart';

/// 3줄 요약: 흰 카드(모서리 14, 테두리, 그림자), 위쪽 민트 알약 라벨, 줄 사이 선.
/// 상세와 숏츠가 같은 컴포넌트. 상세(`large`)는 글자 13.5·줄 위아래 10, 숏츠는 13·8입니다.
/// 번호·점은 쓰지 않습니다.
class SummaryBlock extends StatelessWidget {
  const SummaryBlock(this.lines, {super.key, this.large = false});

  final List<String> lines;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: large
          ? const EdgeInsets.fromLTRB(16, 14, 16, 4)
          : const EdgeInsets.fromLTRB(14, 12, 14, 2),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
        boxShadow: AppShadows.cardStrong,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 20,
            padding: const EdgeInsets.symmetric(horizontal: 9),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.mintBackground,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '3줄 요약',
              style: ts(
                10.5,
                weight: FontWeight.w800,
                color: AppColors.mintDark,
                height: 1,
              ),
            ),
          ),
          SizedBox(height: large ? 4 : 2),
          for (final (i, line) in lines.indexed) ...[
            if (i > 0)
              const Divider(height: 1, thickness: 1, color: AppColors.line),
            Padding(
              padding: EdgeInsets.symmetric(vertical: large ? 10 : 8),
              child: Text(
                line,
                style: ts(
                  large ? 13.5 : 13,
                  weight: FontWeight.w500,
                  color: AppColors.ink,
                  height: large ? 1.6 : 1.55,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
