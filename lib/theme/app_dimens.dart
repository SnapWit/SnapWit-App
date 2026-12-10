/// SnapWit 디자인 기준 치수.
abstract final class AppDimens {
  static const cardRadius = 6.0;
  static const sheetRadius = 8.0;

  /// 숏츠 카드만 14. 다른 카드와 통일할지는 아직 정해지지 않았습니다.
  static const shortsCardRadius = 14.0;

  static const appBarHeight = 56.0;
  static const bottomNavHeight = 56.0;

  static const pagePadding = 14.0;
  static const sectionGap = 18.0;
  static const sectionTitleGap = 8.0;

  /// 12/9 간격 규칙: 구역 제목→내용 10, 구역과 구역 사이 32. 구역 사이가 항상 더 큽니다.
  static const titleToContent = 10.0;
  static const zoneGap = 32.0;

  /// 기록 화면만 제목→내용 16, 구역 사이 36.
  static const historyTitleToContent = 16.0;
  static const historyZoneGap = 36.0;

  static const buttonHeight = 36.0;
  static const tabIconSize = 22.0;

  static const minTouchTarget = 40.0;
}
