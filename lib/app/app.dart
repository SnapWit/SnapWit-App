import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_theme.dart';
import 'router.dart';

class SnapWitApp extends ConsumerWidget {
  const SnapWitApp({super.key, this.theme});

  /// 지정하지 않으면 [AppFont] 글꼴을 적용한 기본 테마를 씁니다.
  final ThemeData? theme;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'SnapWit',
      debugShowCheckedModeBanner: false,
      theme: theme ?? AppTheme.light(),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
