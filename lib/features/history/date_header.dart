import 'package:flutter/material.dart';

import '../../shared/widgets.dart';

/// 날짜 구역 제목. 오른쪽에 개수.
class DateHeader extends StatelessWidget {
  const DateHeader(this.label, this.count, {super.key});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.feedBackground,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: ts(
                12.5,
                weight: FontWeight.w700,
                color: AppColors.secondary,
              ),
            ),
          ),
          Text('$count개', style: ts(10.5, color: AppColors.secondary)),
        ],
      ),
    );
  }
}
