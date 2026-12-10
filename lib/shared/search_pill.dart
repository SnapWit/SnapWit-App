import 'package:flutter/material.dart';

import 'widgets.dart';

/// 알약 모양 검색창. 높이 44.
class SearchPill extends StatelessWidget {
  const SearchPill({
    super.key,
    this.controller,
    this.autofocus = false,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
    this.borderWidth = 1.5,
    this.shadow = AppShadows.chip,
  });

  /// 테두리 두께와 그림자. 숏츠 상단 바에서는 1px + 부드러운 그림자를 씁니다.
  final double borderWidth;
  final List<BoxShadow> shadow;

  final TextEditingController? controller;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  /// 지정하면 입력하지 않고 누르기만 합니다.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.inputLine, width: borderWidth),
        boxShadow: shadow,
      ),
      child: Row(
        children: [
          const AppIcon(AppIcons.search, size: 20, color: AppColors.secondary),
          const SizedBox(width: 8),
          Expanded(
            child: onTap != null
                ? Text('궁금한 잡지식 검색', style: ts(13, color: AppColors.secondary))
                : TextField(
                    controller: controller,
                    autofocus: autofocus,
                    onChanged: onChanged,
                    onSubmitted: onSubmitted,
                    textInputAction: TextInputAction.search,
                    style: ts(13.5),
                    decoration: InputDecoration(
                      hintText: '궁금한 잡지식 검색',
                      hintStyle: ts(13, color: AppColors.secondary),
                      filled: false,
                      contentPadding: EdgeInsets.zero,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
