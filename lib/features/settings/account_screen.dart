import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/google_logo.dart';
import '../../shared/sheets.dart';
import '../../shared/widgets.dart';
import '../../state/app_state.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  Future<void> _logOut(BuildContext context, WidgetRef ref) async {
    final session = ref.read(sessionProvider.notifier);
    final ok = await confirmSheet(
      context,
      title: '로그아웃할까요?',
      message: '기록은 계정에 남아 있어요.',
      confirm: '로그아웃',
    );
    if (ok) session.logOut();
  }

  Future<void> _leave(BuildContext context, WidgetRef ref) async {
    final session = ref.read(sessionProvider.notifier);
    final library = ref.read(libraryProvider.notifier);
    final viewed = ref.read(viewedProvider.notifier);
    final solved = ref.read(solvedProvider.notifier);
    final interests = ref.read(interestsProvider.notifier);
    final sources = ref.read(sourcesProvider.notifier);
    final ok = await confirmSheet(
      context,
      title: '탈퇴하고 데이터를 삭제할까요?',
      message:
          '좋아요, 그룹, 본 정보, 푼 문제, 관심 분야, 출처 설정이 모두 삭제돼요. '
          '문의와 답변은 계정 연결을 끊어 익명으로 보관하고, 답변용 이메일은 지워요.',
      confirm: '탈퇴',
      danger: true,
    );
    if (!ok) return;
    try {
      // 서버에서 내 데이터를 모두 지웁니다(좋아요, 그룹, 기록, 관심 분야, 출처 설정).
      await session.deleteAccount();
    } catch (_) {
      if (context.mounted) showToast(context, '탈퇴하지 못했어요. 잠시 뒤에 다시 해 주세요');
      return;
    }
    library.clear();
    viewed.forget();
    solved.forget();
    await interests.apply(const []);
    sources.clear();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loggedIn = ref.watch(sessionProvider).loggedIn;
    final note = ts(11.5, color: AppColors.secondary, height: 1.6);
    return Scaffold(
      appBar: const SubBar(title: '계정 연동'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 16, 14, 20),
        children: [
          const SectionHeader('연동 상태', gap: AppDimens.titleToContent),
          CardBox(
            radius: 14,
            child: loggedIn
                ? Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(18)
                            .copyWith(left: 16, right: 16),
                        child: Row(
                          children: [
                            const CircleAvatar(
                              radius: 26,
                              backgroundColor: AppColors.mintBackground,
                              child: AppIcon(
                                AppIcons.userCircleF,
                                size: 30,
                                color: AppColors.mintDark,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Google 계정 연동됨',
                                    style: ts(16, weight: FontWeight.w800),
                                  ),
                                  const SizedBox(height: 2),
                                  // 서버가 이름·이메일을 아직 주지 않아 예시 문구입니다.
                                  Text(
                                    '예시 계정',
                                    style: ts(12.5, color: AppColors.secondary),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const _InfoRow('로그인 방식', 'Google', logo: true),
                      const _InfoRow('가입일', '-'),
                      const _InfoRow('마지막 동기화', '방금'),
                    ],
                  )
                : Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '로그인 안 함 · 이 기기에만 저장돼요',
                          style: ts(13, weight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text('카드 보기, 숏츠, 퀴즈는 로그인 없이 쓸 수 있어요', style: note),
                      ],
                    ),
                  ),
          ),
          const SizedBox(height: AppDimens.zoneGap),
          if (loggedIn) ...[
            const SectionHeader('계정 관리', gap: AppDimens.titleToContent),
            AppButton(
              '로그아웃',
              kind: ButtonKind.outline,
              onPressed: () => _logOut(context, ref),
            ),
            const SizedBox(height: 10),
            AppButton(
              '탈퇴하고 데이터 삭제',
              kind: ButtonKind.danger,
              onPressed: () => _leave(context, ref),
            ),
            const SizedBox(height: 10),
            Text('탈퇴하면 서버에 저장된 기록이 모두 지워져요.', style: note),
          ] else ...[
            const SectionHeader('연동하면 쓸 수 있어요', gap: AppDimens.titleToContent),
            const ListCard(
              children: [
                ListRow(icon: AppIcons.bm, title: '좋아요, 북마크와 그룹'),
                ListRow(icon: AppIcons.eye, title: '본 정보 기록'),
                ListRow(icon: AppIcons.check, title: '푼 문제 기록'),
              ],
            ),
            const SizedBox(height: 10),
            Text('연동하면 폰을 바꿔도 그대로 복원돼요.', style: note),
            const SizedBox(height: 12),
            AppButton(
              'Google로 연동',
              iconWidget: const GoogleLogo(size: 16),
              onPressed: () => signInWithToast(context, ref),
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value, {this.logo = false});

  final String label;
  final String value;
  final bool logo;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: AppColors.line)),
    ),
    child: Row(
      children: [
        Text(label, style: ts(13, color: AppColors.secondary)),
        const Spacer(),
        if (logo) ...[const GoogleLogo(size: 15), const SizedBox(width: 6)],
        Text(value, style: ts(13, weight: FontWeight.w500)),
      ],
    ),
  );
}
