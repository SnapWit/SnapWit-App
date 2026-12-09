import 'package:flutter/material.dart';

import 'app_colors.dart';

/// SnapWit 디자인 기준 글자 스타일. 글꼴은 테마에서 입힙니다.
abstract final class AppTextStyles {
  static const logo = TextStyle(
    fontSize: 19,
    fontWeight: FontWeight.w900,
    letterSpacing: -0.57,
    color: AppColors.ink,
  );

  /// 카드 제목은 20~25 범위. 큰 카드는 copyWith(fontSize: 25)로 씁니다.
  static const cardTitle = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w800,
    color: AppColors.ink,
  );
  static const sectionTitle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );
  static const body = TextStyle(
    fontSize: 12,
    height: 1.7,
    color: AppColors.ink,
  );
  static const summary = TextStyle(
    fontSize: 11.5,
    height: 1.55,
    color: AppColors.secondary,
  );
  static const button = TextStyle(fontSize: 13, fontWeight: FontWeight.w700);
  static const chip = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );
  static const tab = TextStyle(fontSize: 10.5, color: AppColors.secondary);
  static const meta = TextStyle(fontSize: 10, color: AppColors.meta);
}
