import 'package:flutter/painting.dart';

/// SnapWit 디자인 기준 높이(그림자). 높이 0은 그림자가 없습니다.
abstract final class AppShadows {
  /// 높이 1: 카드, 칩, 목록
  static const card = [
    BoxShadow(color: Color(0x1412343B), offset: Offset(0, 1), blurRadius: 2),
    BoxShadow(color: Color(0x1212343B), offset: Offset(0, 4), blurRadius: 14),
  ];

  /// 높이 1, 아래 그림자가 조금 더 진한 카드: 3줄 요약, 좋아요 많은 카드 순위 카드.
  static const cardStrong = [
    BoxShadow(color: Color(0x1412343B), offset: Offset(0, 1), blurRadius: 2),
    BoxShadow(color: Color(0x1F12343B), offset: Offset(0, 4), blurRadius: 14),
  ];

  /// 칸을 이어 붙인 목록(내 관심 분야): 위 1px 선 + 아래 두 겹.
  static const tileList = [
    BoxShadow(color: Color(0xFFE3EAEC), offset: Offset(0, -1)),
    BoxShadow(color: Color(0x1A12343B), offset: Offset(0, 2), blurRadius: 3),
    BoxShadow(
      color: Color(0x2412343B),
      offset: Offset(0, 6),
      blurRadius: 12,
      spreadRadius: -2,
    ),
  ];

  /// 상단 앱바의 연속 일수 칩, 숏츠 검색창·출처 필.
  static const softChip = [
    BoxShadow(color: Color(0x1F12343B), offset: Offset(0, 1), blurRadius: 3),
  ];

  /// 지금 화제 포스터 카드(테두리 없음).
  static const poster = [
    BoxShadow(color: Color(0x4712343B), offset: Offset(0, 1), blurRadius: 2),
    BoxShadow(
      color: Color(0x4D12343B),
      offset: Offset(0, 6),
      blurRadius: 12,
      spreadRadius: -2,
    ),
  ];

  /// 칩, 알약 버튼, 검색창
  static const chip = [
    BoxShadow(color: Color(0x4712343B), offset: Offset(0, 1), blurRadius: 2),
    BoxShadow(
      color: Color(0x3812343B),
      offset: Offset(0, 3),
      blurRadius: 4,
      spreadRadius: -1,
    ),
  ];

  /// 검색의 분야 칩: 칩보다 조금 더 떠 있습니다.
  static const chipRaised = chip;

  /// 퀴즈 O/X 카드
  static const choiceCard = [
    BoxShadow(color: Color(0x4212343B), offset: Offset(0, 2), blurRadius: 2),
    BoxShadow(
      color: Color(0x3812343B),
      offset: Offset(0, 4),
      blurRadius: 5,
      spreadRadius: -1,
    ),
  ];

  /// 퀴즈 O/X 카드: 카드 색을 따라가는 같은 모양의 두 겹 그림자.
  static List<BoxShadow> choiceTinted(Color color) => [
    BoxShadow(
      color: color.withValues(alpha: 0.26),
      offset: const Offset(0, 2),
      blurRadius: 2,
    ),
    BoxShadow(
      color: color.withValues(alpha: 0.22),
      offset: const Offset(0, 4),
      blurRadius: 5,
      spreadRadius: -1,
    ),
  ];

  /// 숏츠 카드
  static const shortCard = [
    BoxShadow(color: Color(0x2412343B), offset: Offset(0, 2), blurRadius: 4),
    BoxShadow(color: Color(0x3D12343B), offset: Offset(0, 12), blurRadius: 30),
  ];

  /// 민트 버튼
  static const button = [
    BoxShadow(color: Color(0x591B9B6C), offset: Offset(0, 2), blurRadius: 6),
  ];

  /// 높이 2: 상단 앱바, 하단 탭
  static const bar = [
    BoxShadow(color: Color(0x1F12343B), offset: Offset(0, 2), blurRadius: 8),
  ];

  /// 하단 탭: 위로 퍼지는 그림자(0 -2 8, 12%).
  static const tabBar = [
    BoxShadow(color: Color(0x1F12343B), offset: Offset(0, -2), blurRadius: 8),
  ];

  /// 높이 3: 옵션 메뉴, 바텀시트
  static const overlay = [
    BoxShadow(color: Color(0x3812343B), offset: Offset(0, 8), blurRadius: 24),
  ];
}
