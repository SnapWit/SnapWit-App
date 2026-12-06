import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../shared/widgets.dart';
import '../../state/app_state.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    void go(String route) => context.push(route);

    return Scaffold(
      // 탭 화면의 앱바는 내용 없이 빈 바로 둡니다.
      appBar: AppBar(),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
          children: [
            const SectionHeader('내 설정'),
            ListCard(
              children: [
                ListRow(
                  icon: AppIcons.userCircle,
                  title: '계정 연동',
                  value: session.loggedIn ? '연동됨' : '로그인 안 함',
                  onTap: () => go(Routes.account),
                ),
                ListRow(
                  icon: AppIcons.squaresFour,
                  title: '관심 분야',
                  value: '${ref.watch(interestsProvider).length}개',
                  onTap: () => go(Routes.interests),
                ),
                ListRow(
                  icon: AppIcons.moon,
                  title: '다크모드',
                  trailing: ToggleSwitch(
                    label: '다크모드',
                    value: session.darkMode,
                    onChanged: (v) {
                      ref.read(sessionProvider.notifier).setDarkMode(v);
                      if (v) showToast(context, '어두운 색은 아직 디자인에 없어요');
                    },
                  ),
                ),
                ListRow(
                  icon: AppIcons.globe,
                  title: '출처 설정',
                  onTap: () => go(Routes.sources),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const SectionHeader('문의'),
            ListCard(
              children: [
                ListRow(
                  icon: AppIcons.chatCircleText,
                  title: '문의하기',
                  onTap: () => go(Routes.inquiry()),
                ),
                ListRow(
                  icon: AppIcons.clock,
                  title: '문의 내역',
                  value: '${ref.watch(inquiriesProvider).length}건',
                  onTap: () => go(Routes.inquiries),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const SectionHeader('정보'),
            ListCard(
              children: [
                ListRow(
                  icon: AppIcons.info,
                  title: '출처 · 라이선스',
                  onTap: () => go(Routes.licenses),
                ),
                ListRow(
                  icon: AppIcons.shieldCheck,
                  title: '개인정보처리방침',
                  onTap: () => go(Routes.privacy),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'SnapWit 0.1 (프로토타입)',
              textAlign: TextAlign.center,
              style: ts(11.5, color: AppColors.secondary),
            ),
          ],
        ),
      ),
    );
  }
}
