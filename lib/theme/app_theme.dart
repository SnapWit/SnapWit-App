import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_dimens.dart';
import 'app_font.dart';
import 'app_text_styles.dart';

abstract final class AppTheme {
  /// [AppFont] 글꼴을 적용한 밝은 테마.
  static ThemeData light() => build(font: AppFont.apply);

  /// [font]로 글꼴을 입힙니다. 테스트에서는 기본값(시스템 글꼴)을 씁니다.
  static ThemeData build({TextStyle Function(TextStyle)? font}) {
    final apply = font ?? (TextStyle style) => style;

    final scheme = ColorScheme.fromSeed(seedColor: AppColors.mint).copyWith(
      primary: AppColors.mint,
      onPrimary: Colors.white,
      primaryContainer: AppColors.mintBackground,
      onPrimaryContainer: AppColors.mintDark,
      secondary: AppColors.aqua,
      onSecondary: AppColors.ink,
      surface: AppColors.card,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.secondary,
      outline: AppColors.line,
      outlineVariant: AppColors.line,
      error: AppColors.wrong,
    );

    final textTheme = TextTheme(
      headlineSmall: apply(AppTextStyles.cardTitle.copyWith(fontSize: 25)),
      titleLarge: apply(AppTextStyles.cardTitle),
      titleSmall: apply(AppTextStyles.sectionTitle),
      bodyLarge: apply(AppTextStyles.body),
      bodyMedium: apply(AppTextStyles.body),
      bodySmall: apply(AppTextStyles.summary),
      labelLarge: apply(AppTextStyles.button),
      labelMedium: apply(AppTextStyles.chip),
      labelSmall: apply(AppTextStyles.meta),
    );

    const cardShape = RoundedRectangleBorder(
      side: BorderSide(color: AppColors.line),
      borderRadius: BorderRadius.all(Radius.circular(AppDimens.cardRadius)),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: AppColors.card,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      appBarTheme: AppBarTheme(
        toolbarHeight: AppDimens.appBarHeight,
        backgroundColor: AppColors.card,
        foregroundColor: AppColors.ink,
        elevation: 2,
        scrolledUnderElevation: 2,
        shadowColor: const Color(0x1F12343B),
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleSpacing: AppDimens.pagePadding,
        titleTextStyle: apply(AppTextStyles.logo),
        shape: const Border(bottom: BorderSide(color: AppColors.barLine)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: AppDimens.bottomNavHeight,
        backgroundColor: AppColors.card,
        elevation: 0,
        indicatorColor: Colors.transparent,
        labelPadding: EdgeInsets.zero,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: AppDimens.tabIconSize,
            color: states.contains(WidgetState.selected)
                ? AppColors.mintDark
                : AppColors.secondary,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => apply(
            states.contains(WidgetState.selected)
                ? AppTextStyles.tab.copyWith(
                    color: AppColors.mintDark,
                    fontWeight: FontWeight.w700,
                  )
                : AppTextStyles.tab,
          ),
        ),
      ),
      cardTheme: const CardThemeData(
        color: AppColors.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: cardShape,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppDimens.sheetRadius),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, AppDimens.buttonHeight),
          textStyle: apply(AppTextStyles.button),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(
              Radius.circular(AppDimens.cardRadius),
            ),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        // 토스트: rgba(18,52,59,.92), 흰 글자 12, 알약 모양.
        backgroundColor: const Color(0xEB12343B),
        insetPadding: const EdgeInsets.fromLTRB(24, 0, 24, 72),
        contentTextStyle: const TextStyle(fontSize: 12, color: Colors.white),
        shape: const StadiumBorder(),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        isDense: true,
        filled: true,
        fillColor: AppColors.card,
        hintStyle: apply(
          const TextStyle(fontSize: 13, color: AppColors.secondary),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
        enabledBorder: _inputBorder(AppColors.inputLine),
        focusedBorder: _inputBorder(AppColors.mint),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.line,
        thickness: 1,
        space: 1,
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size.square(AppDimens.minTouchTarget),
        ),
      ),
    );
  }

  static OutlineInputBorder _inputBorder(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppDimens.cardRadius),
    borderSide: BorderSide(color: color, width: 1.5),
  );
}
