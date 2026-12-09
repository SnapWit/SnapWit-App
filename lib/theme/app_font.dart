import 'package:flutter/painting.dart';

/// 화면에서 직접 만드는 글자 스타일에 글꼴을 입힙니다.
///
/// 앱은 시작할 때 Noto Sans KR을 넣고, 테스트는 시스템 글꼴을 그대로 씁니다.
abstract final class AppFont {
  static TextStyle Function(TextStyle) apply = _plain;

  static TextStyle _plain(TextStyle style) => style;

  static void reset() => apply = _plain;
}

/// 크기, 굵기, 색으로 만드는 글자 스타일.
TextStyle ts(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color color = const Color(0xFF12343B),
  double? height,
  double? spacing,
  TextDecoration? decoration,
}) => AppFont.apply(
  TextStyle(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: spacing,
    decoration: decoration,
    decorationColor: color,
  ),
);
