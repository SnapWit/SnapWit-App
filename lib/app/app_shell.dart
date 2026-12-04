import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';
import '../theme/app_shadows.dart';

/// 하단 탭 4개를 가진 앱의 바깥 틀.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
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
            onDestinationSelected: (index) => shell.goBranch(
              index,
              initialLocation: index == shell.currentIndex,
            ),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                label: '홈',
              ),
              NavigationDestination(
                icon: Icon(Icons.play_circle_outline),
                label: '숏츠',
              ),
              NavigationDestination(icon: Icon(Icons.history), label: '기록'),
              NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                label: '설정',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
