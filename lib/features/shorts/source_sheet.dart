import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../data/models.dart';
import '../../shared/card_actions.dart';
import '../../shared/widgets.dart';

/// 숏츠의 "참고한 출처" 시트.
Future<void> showSourceSheet(BuildContext context, TriviaCard card) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    barrierColor: const Color(0x6612343B),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
    ),
    builder: (sheet) {
      void leaveFor(VoidCallback go) {
        Navigator.pop(sheet);
        go();
      }

      return SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.line,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '참고한 출처 ${card.sources.length}',
                      style: ts(15, weight: FontWeight.w700),
                    ),
                  ),
                  InkWell(
                    onTap: () =>
                        leaveFor(() => context.push(Routes.sourceSettings)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Text(
                            '출처 설정',
                            style: ts(12, color: AppColors.secondary),
                          ),
                          const AppIcon(
                            AppIcons.right,
                            size: 14,
                            color: AppColors.secondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              for (final s in card.sources)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: CardBox(
                    onTap: () => openSource(context, s),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: AppColors.soft,
                          child: Text(
                            s.initial,
                            style: ts(
                              12,
                              weight: FontWeight.w700,
                              color: AppColors.secondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.name,
                                style: ts(13, weight: FontWeight.w700),
                              ),
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      s.domain,
                                      style: ts(11, color: AppColors.secondary),
                                    ),
                                  ),
                                  if (s.tag != null) ...[
                                    const SizedBox(width: 6),
                                    Pill(
                                      s.tag!,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 1,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                        const AppIcon(
                          AppIcons.right,
                          size: 16,
                          color: AppColors.secondary,
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              Text(
                '이 글은 위 출처를 바탕으로 AI가 정리했어요. 오류가 있으면 문의하기로 알려 주세요.',
                style: ts(11, color: AppColors.secondary, height: 1.55),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: InkWell(
                  onTap: () => leaveFor(() => reportCard(context, card.id)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      '신고',
                      style: ts(
                        11,
                        color: AppColors.secondary,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
