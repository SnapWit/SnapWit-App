import 'package:flutter/material.dart';

import '../../shared/widgets.dart';

/// 출처 · 라이선스, 개인정보처리방침. 본문은 아직 정해지지 않았습니다.
class DocScreen extends StatelessWidget {
  const DocScreen({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: SubBar(title: title),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          const EmptyNote(
            '내용을 준비하고 있어요',
            message: '출시 전에 이 화면에 본문을 넣어요.',
            icon: AppIcons.info,
          ),
          if (title.contains('라이선스'))
            AppButton(
              '오픈소스 라이선스 보기',
              kind: ButtonKind.outline,
              onPressed: () =>
                  showLicensePage(context: context, applicationName: 'SnapWit'),
            ),
        ],
      ),
    );
  }
}
