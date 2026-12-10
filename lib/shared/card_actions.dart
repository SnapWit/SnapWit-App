/// 카드에서 하는 일: 열기, 좋아요, 북마크, 공유, 신고, 원문 열기.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/routes.dart';
import '../data/models.dart';
import 'sheets.dart';
import 'widgets.dart';
import '../state/app_state.dart';

void openCard(BuildContext context, String cardId) =>
    context.push(Routes.card(cardId));

Future<void> toggleLike(
  BuildContext context,
  WidgetRef ref,
  String cardId,
) async {
  final library = ref.read(libraryProvider.notifier);
  if (!await requireLogin(context, ref)) return;
  if (!await library.toggleLike(cardId) && context.mounted) {
    showToast(context, '좋아요를 저장하지 못했어요. 잠시 뒤에 다시 해 주세요');
  }
}

Future<void> bookmark(
  BuildContext context,
  WidgetRef ref,
  String cardId,
) async {
  if (!await requireLogin(context, ref) || !context.mounted) return;
  await groupPickerSheet(context, cardId);
}

Future<void> shareCard(TriviaCard card) async {
  await SharePlus.instance.share(
    ShareParams(text: '${card.title}\n${card.preview}\n- SnapWit'),
  );
}

void reportCard(BuildContext context, String cardId) =>
    context.push(Routes.inquiry(cardId: cardId));

Future<void> openSource(BuildContext context, CardSource source) =>
    openLink(context, source.url);

Future<void> openLink(BuildContext context, Uri url) async {
  try {
    if (await launchUrl(url, mode: LaunchMode.externalApplication)) {
      return;
    }
  } catch (_) {
    // 아래 안내로 이어집니다.
  }
  if (context.mounted) showToast(context, '원문을 열지 못했어요');
}

List<MenuAction> shareAndReport(BuildContext context, TriviaCard card) => [
  MenuAction('공유', () => shareCard(card), icon: AppIcons.share),
  MenuAction('신고', () => reportCard(context, card.id), icon: AppIcons.flag),
];
