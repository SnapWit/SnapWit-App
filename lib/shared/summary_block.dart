import 'package:flutter/material.dart';

import 'widgets.dart';

/// 3줄 요약: 흰 카드(모서리 14, 테두리, 그림자), 위쪽 민트 알약 라벨, 줄 사이 선.
/// 상세와 숏츠가 같은 컴포넌트. 상세(`large`)는 글자 13.5·줄 위아래 10, 숏츠는 13·8입니다.
/// 줄 번호: 동그라미 없이 진한 민트(#1B9B6C) 숫자 1·2·3, 굵기 900, 크기·줄높이는 본문과 같고
/// 줄 왼쪽 여백 24 (캔버스 `.dsum p::before`, `.sum p::before`).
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
          // 라벨은 글자 폭만큼만(캔버스 `align-self:flex-start`, `inline-flex`).
          // alignment를 주면 Container가 가로로 꽉 차므로 쓰지 않습니다.
          Container(
            height: 20,
            padding: const EdgeInsets.symmetric(horizontal: 9),
            decoration: BoxDecoration(
              color: AppColors.mintBackground,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              widthFactor: 1,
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
          ),
          SizedBox(height: large ? 4 : 2),
          for (final (i, line) in lines.indexed) ...[
            if (i > 0)
              const Divider(height: 1, thickness: 1, color: AppColors.line),
            Padding(
              padding: EdgeInsets.symmetric(vertical: large ? 10 : 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 24,
                    child: Text(
                      '${i + 1}',
                      style: ts(
                        large ? 13.5 : 13,
                        weight: FontWeight.w900,
                        color: AppColors.mintDark,
                        height: large ? 1.6 : 1.55,
                      ),
                    ),
                  ),
                  Expanded(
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
              ),
            ),
          ],
        ],
      ),
    );
  }
}
