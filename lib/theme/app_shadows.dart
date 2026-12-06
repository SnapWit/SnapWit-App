import 'package:flutter/painting.dart';

/// SnapWit 디자인 기준 높이(그림자). 높이 0은 그림자가 없습니다.
abstract final class AppShadows {
  /// 높이 1: 카드, 칩, 목록
  static const card = [
    BoxShadow(color: Color(0x1412343B), offset: Offset(0, 1), blurRadius: 2),
    BoxShadow(color: Color(0x1212343B), offset: Offset(0, 4), blurRadius: 14),
  ];

  /// 선 없이 떠 있는 영역: 흰 배경 위에서 가장자리만 은은하게 보입니다.
  static const soft = [
    BoxShadow(color: Color(0x0F12343B), offset: Offset(0, 2), blurRadius: 16),
    BoxShadow(color: Color(0x0A12343B), offset: Offset(0, 0), blurRadius: 2),
  ];

  /// 칩, 알약 버튼, 검색창
  static const chip = [
    BoxShadow(color: Color(0x1F12343B), offset: Offset(0, 1), blurRadius: 3),
  ];

  /// 민트 버튼
  static const button = [
    BoxShadow(color: Color(0x591B9B6C), offset: Offset(0, 2), blurRadius: 6),
  ];

  /// 높이 2: 상단 앱바, 하단 탭
  static const bar = [
    BoxShadow(color: Color(0x1F12343B), offset: Offset(0, 2), blurRadius: 8),
  ];

  /// 높이 3: 옵션 메뉴, 바텀시트
  static const overlay = [
    BoxShadow(color: Color(0x3812343B), offset: Offset(0, 8), blurRadius: 24),
  ];
}
