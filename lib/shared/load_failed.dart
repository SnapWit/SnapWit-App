import 'package:flutter/material.dart';

import 'widgets.dart';

/// 서버에서 데이터를 못 받았을 때 보여 주는 안내와 다시 시도 버튼.
class LoadFailed extends StatelessWidget {
  const LoadFailed({super.key, required this.onRetry, this.message});

  final VoidCallback onRetry;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message ?? '불러오지 못했어요',
              textAlign: TextAlign.center,
              style: ts(13, color: AppColors.secondary, height: 1.6),
            ),
            const SizedBox(height: 12),
            AppButton('다시 시도', expand: false, onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}

/// 안내를 화면 한가운데에 둡니다. [onRefresh]를 주면 당겨서 새로고침할 수 있습니다.
class CenteredState extends StatelessWidget {
  const CenteredState({super.key, required this.child, this.onRefresh});

  final Widget child;
  final RefreshCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final body = LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: box.maxWidth,
            minHeight: box.maxHeight,
          ),
          child: Center(child: child),
        ),
      ),
    );
    final refresh = onRefresh;
    return refresh == null
        ? body
        : RefreshIndicator(onRefresh: refresh, child: body);
  }
}

/// 처음 불러오는 중.
class Loading extends StatelessWidget {
  const Loading({super.key});

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator());
}
