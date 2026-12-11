/// 여러 화면이 함께 쓰는 부품.
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_font.dart';
import '../theme/app_shadows.dart';
import 'app_icon.dart';
import 'format.dart';

export '../theme/app_colors.dart';
export '../theme/app_dimens.dart';
export '../theme/app_font.dart';
export '../theme/app_shadows.dart';
export 'app_icon.dart';
export 'format.dart';

/// 흰 카드: 1px 선, 모서리 6, 높이 1 그림자.
class CardBox extends StatelessWidget {
  const CardBox({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.onTap,
    this.color = AppColors.card,
    this.borderColor = AppColors.line,
    this.radius = AppDimens.cardRadius,
    this.shadow = AppShadows.card,
    this.width,
    this.height,
    this.constraints,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color color;
  final Color borderColor;
  final double radius;
  final List<BoxShadow> shadow;
  final double? width;
  final double? height;
  final BoxConstraints? constraints;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    return Container(
      width: width,
      height: height,
      constraints: constraints,
      decoration: BoxDecoration(borderRadius: shape, boxShadow: shadow),
      child: Material(
        color: color,
        shape: RoundedRectangleBorder(
          borderRadius: shape,
          side: BorderSide(color: borderColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// 카드 안의 줄들을 선으로 나눠 쌓습니다.
class ListCard extends StatelessWidget {
  const ListCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, child) in children.indexed) ...[
            if (i > 0) const Divider(),
            child,
          ],
        ],
      ),
    );
  }
}

/// 설정과 기록에서 쓰는 한 줄.
class ListRow extends StatelessWidget {
  const ListRow({
    super.key,
    required this.title,
    this.icon,
    this.leading,
    this.subtitle,
    this.value,
    this.trailing,
    this.onTap,
  });

  final String title;
  final IconPath? icon;
  final Widget? leading;
  final String? subtitle;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              if (icon != null) ...[
                AppIcon(icon!, color: AppColors.secondary),
                const SizedBox(width: 12),
              ],
              if (leading != null) ...[leading!, const SizedBox(width: 12)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: ts(13.5, weight: FontWeight.w500)),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: ts(11.5, color: AppColors.secondary),
                      ),
                  ],
                ),
              ),
              if (value != null)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    value!,
                    style: ts(12, color: AppColors.secondary),
                  ),
                ),
              if (trailing != null)
                trailing!
              else if (onTap != null)
                const AppIcon(
                  AppIcons.right,
                  size: 16,
                  color: AppColors.disabled,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 구역 제목(14/700)과 오른쪽의 더보기.
class SectionHeader extends StatelessWidget {
  const SectionHeader(
    this.title, {
    super.key,
    this.action,
    this.actionIcon = AppIcons.right,
    this.onAction,
    this.gap = AppDimens.sectionTitleGap,
  });

  final String title;

  /// 제목 아래 간격.
  final double gap;
  final String? action;
  final IconPath? actionIcon;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: gap),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: ts(14, weight: FontWeight.w700)),
          ),
          if (action != null)
            InkWell(
              onTap: onAction,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Text(action!, style: ts(11.5, color: AppColors.secondary)),
                    if (actionIcon != null)
                      AppIcon(
                        actionIcon!,
                        size: 12,
                        color: AppColors.secondary,
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 가로로 넘기는 줄. 화면 폭 전체를 쓰고 양 끝에 14를 비웁니다.
class HorizontalStrip extends StatelessWidget {
  const HorizontalStrip({
    super.key,
    required this.children,
    this.physics,
    this.padding = const EdgeInsets.fromLTRB(14, 2, 14, 8),
  });

  final List<Widget> children;
  final ScrollPhysics? physics;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: physics,
      padding: padding,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, child) in children.indexed) ...[
              if (i > 0) const SizedBox(width: 10),
              child,
            ],
          ],
        ),
      ),
    );
  }
}

/// 좌우 화면 여백(14)을 두는 칸.
class Inset extends StatelessWidget {
  const Inset({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppDimens.pagePadding),
    child: child,
  );
}

/// 조회수, 좋아요 같은 작은 숫자.
class Stat extends StatelessWidget {
  const Stat(this.icon, this.label, {super.key, this.iconSize = 11});

  Stat.views(int n, {super.key, this.iconSize = 11})
    : icon = AppIcons.eye,
      label = compactCount(n);

  Stat.likes(int n, {super.key, this.iconSize = 11})
    : icon = AppIcons.heartF,
      label = compactCount(n);

  final IconPath icon;
  final String label;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppIcon(icon, size: iconSize, color: AppColors.meta),
        const SizedBox(width: 2),
        Text(label, style: ts(9.5, color: AppColors.meta)),
      ],
    );
  }
}

/// 연한 민트 알약.
class Pill extends StatelessWidget {
  const Pill(
    this.label, {
    super.key,
    this.background = AppColors.mintBackground,
    this.color = AppColors.mintDark,
    this.borderColor,
    this.size = 10,
    this.padding = const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
  });

  final String label;
  final Color background;
  final Color color;
  final Color? borderColor;
  final double size;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: borderColor == null ? null : Border.all(color: borderColor!),
      ),
      child: Text(
        label,
        style: ts(size, weight: FontWeight.w700, color: color),
      ),
    );
  }
}

enum ButtonKind { primary, mintOutline, outline, danger, dangerSolid }

class AppButton extends StatelessWidget {
  const AppButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.kind = ButtonKind.primary,
    this.height = 44,
    this.expand = true,
    this.icon,
    this.iconWidget,
    this.iconGap = 6,
  });

  final String label;
  final VoidCallback? onPressed;
  final ButtonKind kind;
  final double height;
  final bool expand;
  final IconPath? icon;

  /// 색을 바꾸지 않는 그림(4색 Google G 등). 있으면 [icon]보다 우선합니다.
  final Widget? iconWidget;
  final double iconGap;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final (background, foreground, border) = !enabled
        ? (AppColors.soft, AppColors.disabled, null)
        : switch (kind) {
            ButtonKind.primary => (AppColors.mint, Colors.white, null),
            ButtonKind.mintOutline => (
              AppColors.card,
              AppColors.mintDark,
              AppColors.mint,
            ),
            ButtonKind.outline => (
              AppColors.card,
              AppColors.ink,
              AppColors.line,
            ),
            ButtonKind.danger => (
              AppColors.card,
              AppColors.wrong,
              AppColors.dangerLine,
            ),
            ButtonKind.dangerSolid => (AppColors.wrong, Colors.white, null),
          };
    final radius = BorderRadius.circular(AppDimens.cardRadius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: enabled && kind == ButtonKind.primary
            ? AppShadows.button
            : null,
      ),
      child: Material(
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: border == null
              ? BorderSide.none
              : BorderSide(color: border, width: 1.5),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onPressed,
          child: Container(
            height: height,
            width: expand ? double.infinity : null,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (iconWidget != null) ...[
                  iconWidget!,
                  SizedBox(width: iconGap),
                ] else if (icon != null) ...[
                  AppIcon(icon!, size: 17, color: foreground),
                  SizedBox(width: iconGap),
                ],
                Text(
                  label,
                  style: ts(
                    height >= 44 ? 14 : 13,
                    weight: FontWeight.w700,
                    color: foreground,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 알약 모양 선택 칩.
class ChoicePill extends StatelessWidget {
  const ChoicePill(this.label, {super.key, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CardBox(
      radius: 999,
      shadow: AppShadows.chip,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Text(label, style: ts(12.5)),
    );
  }
}

/// 칸이 나뉜 선택 막대.
class Segmented extends StatelessWidget {
  const Segmented({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final List<String> options;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          for (final (i, label) in options.indexed) ...[
            if (i > 0) const SizedBox(width: 3),
            Expanded(
              child: Material(
                color: i == selected ? AppColors.mint : Colors.transparent,
                shape: const StadiumBorder(),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: () => onChanged(i),
                  child: SizedBox(
                    height: 34,
                    child: Center(
                      child: Text(
                        label,
                        style: ts(
                          12.5,
                          weight: i == selected
                              ? FontWeight.w700
                              : FontWeight.w400,
                          color: i == selected
                              ? Colors.white
                              : AppColors.secondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 44×26 스위치.
class ToggleSwitch extends StatelessWidget {
  const ToggleSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      toggled: value,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 44,
            height: 26,
            padding: const EdgeInsets.all(3),
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            decoration: BoxDecoration(
              color: value ? AppColors.mint : const Color(0xFFCFD9DB),
              borderRadius: BorderRadius.circular(999),
            ),
            child: const DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: Color(0x40000000), blurRadius: 2)],
              ),
              child: SizedBox(width: 20, height: 20),
            ),
          ),
        ),
      ),
    );
  }
}

/// 점선 테두리.
class DashedBox extends StatelessWidget {
  const DashedBox({
    super.key,
    required this.child,
    this.color = AppColors.disabled,
    this.radius = AppDimens.cardRadius,
    this.striped = false,
  });

  final Widget child;
  final Color color;
  final double radius;
  final bool striped;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashPainter(color, radius, striped),
      child: child,
    );
  }
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.color, this.radius, this.striped);

  final Color color;
  final double radius;
  final bool striped;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(0.75),
      Radius.circular(radius),
    );
    if (striped) {
      canvas.save();
      canvas.clipRRect(rrect);
      canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.soft);
      final stripe = Paint()
        ..color = const Color(0xFFF8FAFA)
        ..strokeWidth = 10;
      for (var x = 0.0; x < size.width + size.height; x += 28) {
        canvas.drawLine(
          Offset(x, 0),
          Offset(x - size.height, size.height),
          stripe,
        );
      }
      canvas.restore();
    }
    final border = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final metric in (Path()..addRRect(rrect)).computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 8) {
        canvas.drawPath(metric.extractPath(d, d + 4), border);
      }
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) =>
      old.color != color || old.radius != radius || old.striped != striped;
}

/// 광고가 들어갈 자리. AdMob은 아직 연결하지 않았습니다.
class AdSlot extends StatelessWidget {
  const AdSlot(
    this.label, {
    super.key,
    required this.height,
    this.note,
    this.maxWidth = double.infinity,
  });

  /// 홈과 기록의 큰 배너 320×100.
  const AdSlot.banner({super.key})
    : label = '광고 · 큰 배너 320×100',
      height = 106,
      maxWidth = 338,
      note = null;

  final String label;
  final String? note;
  final double height;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: DashedBox(
          striped: true,
          child: SizedBox(
            height: height,
            width: double.infinity,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(label, style: ts(11, color: AppColors.secondary)),
                if (note != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 2, 12, 0),
                    child: Text(
                      note!,
                      textAlign: TextAlign.center,
                      style: ts(11, color: AppColors.secondary),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 비어 있을 때의 안내.
class EmptyNote extends StatelessWidget {
  const EmptyNote(this.title, {super.key, this.message, this.icon});

  final String title;
  final String? message;
  final IconPath? icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      heightFactor: 1,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              // 카드 묶음 아이콘은 앞 카드가 왼쪽으로 치우쳐 있어(256 중 16),
              // 눈에 가운데로 보이도록 그만큼 오른쪽으로 옮깁니다.
              Transform.translate(
                offset: Offset(icon == AppIcons.cards ? 36 * 16 / 256 : 0, 0),
                child: AppIcon(icon!, size: 36, color: AppColors.dashed),
              ),
              const SizedBox(height: 8),
            ],
            Text(title, style: ts(14, weight: FontWeight.w700)),
            if (message != null) ...[
              const SizedBox(height: 6),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: ts(12, color: AppColors.secondary, height: 1.6),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 44×44 아이콘 버튼.
class BarButton extends StatelessWidget {
  const BarButton(this.icon, {super.key, required this.label, this.onTap});

  final IconPath icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: label,
      onPressed: onTap ?? () => Navigator.of(context).maybePop(),
      icon: AppIcon(icon, size: 24),
    );
  }
}

TextStyle barTitleStyle() => ts(17, weight: FontWeight.w800, spacing: -0.34);

/// 하위 화면의 상단 바: 뒤로(또는 닫기), 제목, 더보기.
class SubBar extends StatelessWidget implements PreferredSizeWidget {
  const SubBar({super.key, this.title, this.close = false, this.actions});

  final String? title;
  final bool close;
  final List<Widget>? actions;

  @override
  Size get preferredSize => const Size.fromHeight(AppDimens.appBarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      automaticallyImplyLeading: false,
      leadingWidth: 50,
      leading: Padding(
        padding: const EdgeInsets.only(left: 6),
        child: BarButton(
          close ? AppIcons.x : AppIcons.left,
          label: close ? '닫기' : '뒤로',
        ),
      ),
      titleSpacing: 4,
      title: title == null ? null : Text(title!),
      titleTextStyle: barTitleStyle(),
      actions: [...?actions, const SizedBox(width: 6)],
    );
  }
}

/// 화면 아래에 고정되는 줄.
class BottomBar extends StatelessWidget {
  const BottomBar({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.card,
        border: Border(top: BorderSide(color: AppColors.barLine)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class MenuAction {
  const MenuAction(
    this.label,
    this.onSelected, {
    this.icon,
    this.danger = false,
  });

  final String label;
  final VoidCallback onSelected;
  final IconPath? icon;
  final bool danger;
}

/// ⋮ 버튼과 옵션 메뉴.
class MoreMenu extends StatelessWidget {
  const MoreMenu({
    super.key,
    required this.actions,
    this.child,
    this.size = 24,
  });

  final List<MenuAction> actions;
  final Widget? child;
  final double size;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<MenuAction>(
      tooltip: '옵션',
      padding: EdgeInsets.zero,
      position: PopupMenuPosition.under,
      color: AppColors.card,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      constraints: const BoxConstraints(minWidth: 170),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AppColors.menuLine, width: 1.5),
      ),
      onSelected: (action) => action.onSelected(),
      itemBuilder: (context) => [
        for (final a in actions)
          PopupMenuItem(
            value: a,
            height: 42,
            child: Row(
              children: [
                if (a.icon != null) ...[
                  AppIcon(
                    a.icon!,
                    size: 18,
                    color: a.danger ? AppColors.wrong : AppColors.ink,
                  ),
                  const SizedBox(width: 10),
                ],
                Text(
                  a.label,
                  style: ts(
                    13.5,
                    color: a.danger ? AppColors.wrong : AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
      ],
      child:
          child ??
          SizedBox.square(
            dimension: size >= 24 ? 44 : 32,
            child: Center(
              child: AppIcon(
                AppIcons.more,
                size: size,
                color: size >= 24 ? AppColors.ink : AppColors.secondary,
              ),
            ),
          ),
    );
  }
}

/// 짧은 알림.
void showToast(BuildContext context, String message) {
  // 캔버스 토스트: 글 길이만큼만 차지하는 알약(좌우 14, 위아래 8).
  final style = ts(12, color: Colors.white);
  final screen = MediaQuery.sizeOf(context).width;
  final painter = TextPainter(
    text: TextSpan(text: message, style: style),
    textDirection: TextDirection.ltr,
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 2,
  )..layout(maxWidth: screen - 28 - 28);
  final width = (painter.width + 28).ceilToDouble() + 2;
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(message, textAlign: TextAlign.center, style: style),
        width: width,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        duration: const Duration(seconds: 2),
      ),
    );
}

/// 지운 뒤 잠깐 보이는 되돌리기.
void showUndo(BuildContext context, String message, VoidCallback onUndo) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(message, style: ts(12.5, color: Colors.white)),
        duration: const Duration(seconds: 4),
        persist: false,
        // 캔버스 .snk: 좌우 14, 아래 68, rgba(18,52,59,.94), 모서리 6, 높이 44.
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 68),
        padding: const EdgeInsets.only(left: 14, right: 6),
        backgroundColor: const Color(0xF012343B),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        action: SnackBarAction(
          label: '되돌리기',
          textColor: const Color(0xFF7FE3BE),
          onPressed: onUndo,
        ),
      ),
    );
}

/// 화면 맨 아래 고정 작은 배너 320×50: 화면 폭 전체, 모서리 없음, 위쪽에만 1px 선,
/// 135도 줄무늬 바탕. 아래 시스템 안전영역(제스처 바)까지 같은 바탕으로 채웁니다.
class FixedBannerAd extends StatelessWidget {
  const FixedBannerAd({super.key});

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context).bottom;
    return CustomPaint(
      painter: _StripePainter(),
      child: Container(
        height: 50 + inset,
        width: double.infinity,
        padding: EdgeInsets.only(bottom: inset),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Color(0xFFE3EAEC))),
        ),
        alignment: Alignment.center,
        child: Text(
          '광고 · 작은 배너 320×50',
          textAlign: TextAlign.center,
          style: ts(11, color: AppColors.secondary),
        ),
      ),
    );
  }
}

class _StripePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // 캔버스: repeating-linear-gradient(135deg, #F7F9F9 0 10px, #F2F6F6 10px 20px)
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          const Offset(14.142, 14.142),
          const [
            Color(0xFFF7F9F9),
            Color(0xFFF7F9F9),
            Color(0xFFF2F6F6),
            Color(0xFFF2F6F6),
          ],
          const [0, 0.5, 0.5, 1],
          TileMode.repeated,
        ),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
