import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../data/models.dart';
import '../../shared/card_actions.dart';
import '../../shared/card_image.dart';
import '../../shared/load_failed.dart';
import '../../shared/widgets.dart';
import '../../state/api_providers.dart';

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

      // 목록 카드에는 출처가 없으므로 상세를 받아 옵니다.
      Widget content(WidgetRef ref) {
        final detail = card.sources.isEmpty
            ? ref.watch(cardDetailProvider(card.id))
            : null;
        final loaded = detail == null || detail.hasValue;
        final sources = detail?.value?.sources ?? card.sources;
        final shown = detail?.value ?? card;
        final photos = shown.photoCredits;
        final hasPhoto = photos.isNotEmpty;
        return SingleChildScrollView(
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
                      !loaded
                          ? '참고한 출처'
                          : hasPhoto
                          ? '참고한 출처 ${sources.length} · 사진 ${photos.length}'
                          : '참고한 출처 ${sources.length}',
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
              if (!loaded)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: detail.hasError
                      ? LoadFailed(
                          onRetry: () =>
                              ref.invalidate(cardDetailProvider(card.id)),
                        )
                      : const Loading(),
                ),
              for (final s in sources)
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
              // 사진의 출처는 글 출처와 따로 보여 줍니다(캔버스 `.sgrp`, `.src` + `.thumb`).
              if (hasPhoto) ...[
                const SizedBox(height: 12),
                Text(
                  '사진 출처',
                  style: ts(
                    11,
                    weight: FontWeight.w700,
                    color: AppColors.secondary,
                  ),
                ),
                if (shown.imageUrl != null && shown.imageCredit != null)
                  _PhotoSourceRow(shown.imageCredit!, shown.imageUrl),
                for (final i in shown.images)
                  if (i.credit != null) _PhotoSourceRow(i.credit!, i.url),
              ],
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
        );
      }

      return SafeArea(
        top: false,
        child: Consumer(builder: (_, ref, _) => content(ref)),
      );
    },
  );
}

/// 시트의 "사진 출처" 한 줄: 앞에 사진, 작가, 라이선스.
class _PhotoSourceRow extends StatelessWidget {
  const _PhotoSourceRow(this.credit, this.url);

  final ImageCredit credit;
  final String? url;

  @override
  Widget build(BuildContext context) {
    final link = Uri.tryParse(credit.sourceUrl ?? '');
    final web =
        link != null && (link.isScheme('https') || link.isScheme('http'));
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: CardBox(
        onTap: web ? () => openLink(context, link) : null,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            PhotoThumb(url, size: 32),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    credit.author == null ? '사진 원본' : '사진: ${credit.author}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(13, weight: FontWeight.w700),
                  ),
                  if (credit.license != null)
                    Text(
                      credit.license!,
                      style: ts(11, color: AppColors.secondary),
                    ),
                ],
              ),
            ),
            if (web)
              const AppIcon(
                AppIcons.right,
                size: 16,
                color: AppColors.secondary,
              ),
          ],
        ),
      ),
    );
  }
}
