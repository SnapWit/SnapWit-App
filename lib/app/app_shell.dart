import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../shared/widgets.dart';
import '../state/api_providers.dart';

/// 하단 탭 5개를 가진 앱의 바깥 틀.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  static const _shortsTab = 0;

  /// 퀴즈 탭은 Flutter 기본 Material 아이콘(help_outline / help)을 씁니다.
  static const _tabs = <(String, Widget, Widget)>[
    (
      '숏츠',
      AppIcon(AppIcons.cards, color: AppColors.secondary),
      AppIcon(AppIcons.cardsF, color: AppColors.mintDark),
    ),
    (
      '퀴즈',
      Icon(
        Icons.help_outline,
        size: AppDimens.tabIconSize,
        color: AppColors.secondary,
      ),
      Icon(Icons.help, size: AppDimens.tabIconSize, color: AppColors.mintDark),
    ),
    (
      '홈',
      AppIcon(AppIcons.home, color: AppColors.secondary),
      AppIcon(AppIcons.homeF, color: AppColors.mintDark),
    ),
    (
      '기록',
      AppIcon(AppIcons.clock, color: AppColors.secondary),
      AppIcon(AppIcons.clockF, color: AppColors.mintDark),
    ),
    (
      '설정',
      AppIcon(AppIcons.gear, color: AppColors.secondary),
      AppIcon(AppIcons.gearF, color: AppColors.mintDark),
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.card,
          border: Border(top: BorderSide(color: AppColors.barLine)),
          boxShadow: AppShadows.bar,
        ),
        child: Padding(
          // 경계선이 탭 배경에 가려지지 않게 1만큼 비웁니다.
          padding: const EdgeInsets.only(top: 1),
          child: NavigationBar(
            selectedIndex: shell.currentIndex,
            // 현재 탭을 다시 누르면 그 탭의 첫 화면으로 돌아갑니다.
            onDestinationSelected: (index) {
              // 다른 탭에서 숏츠 탭으로 들어올 때마다 순서를 새로 섞습니다.
              if (index == _shortsTab && shell.currentIndex != _shortsTab) {
                ref.read(shortsShuffleProvider.notifier).reshuffle();
              }
              shell.goBranch(
                index,
                initialLocation: index == shell.currentIndex,
              );
            },
            destinations: [
              for (final (label, icon, selected) in _tabs)
                NavigationDestination(
                  icon: icon,
                  selectedIcon: selected,
                  label: label,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
