import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/google_logo.dart';
import '../../shared/sheets.dart';
import '../../shared/widgets.dart';

/// 로그인하지 않았을 때의 기록 화면.
class GuestRecord extends ConsumerWidget {
  const GuestRecord({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const CircleAvatar(
              radius: 36,
              backgroundColor: AppColors.mintBackground,
              child: AppIcon(
                AppIcons.clockF,
                size: 36,
                color: Color(0xFF34C38F),
              ),
            ),
            const SizedBox(height: 12),
            Text('로그인하면 기록이 저장돼요', style: ts(14, weight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(
              '내가 본 정보, 그룹, 푼 문제는\n계정에 저장돼서 폰을 바꿔도 그대로예요.',
              textAlign: TextAlign.center,
              style: ts(12, color: AppColors.secondary, height: 1.6),
            ),
            const SizedBox(height: 14),
            AppButton(
              'Google로 연동',
              iconWidget: const GoogleLogo(size: 16),
              iconGap: 10,
              height: AppDimens.buttonHeight,
              expand: false,
              onPressed: () => signInWithToast(context, ref),
            ),
          ],
        ),
      ),
    );
  }
}
