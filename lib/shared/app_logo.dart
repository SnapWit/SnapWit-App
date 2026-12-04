import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// 홈 앱바의 로고. "Wit"만 민트색입니다.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return const Text.rich(
      TextSpan(
        text: 'Snap',
        children: [
          TextSpan(
            text: 'Wit',
            style: TextStyle(color: AppColors.mint),
          ),
        ],
      ),
    );
  }
}
