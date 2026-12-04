import 'package:flutter/material.dart';

import '../theme/app_dimens.dart';

/// 아직 내용이 없는 탭 화면.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key, required this.title});

  final Widget title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: title),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppDimens.pagePadding),
          child: Text('준비 중이에요', style: Theme.of(context).textTheme.bodyMedium),
        ),
      ),
    );
  }
}
