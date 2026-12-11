import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models.dart';
import '../../data/card_registry.dart';
import '../../shared/card_actions.dart';
import '../../shared/card_image.dart';
import '../../shared/load_failed.dart';
import '../../shared/markdown_body.dart';
import '../../shared/summary_block.dart';
import '../../shared/widgets.dart';
import '../../state/api_providers.dart';
import '../../state/app_state.dart';

class CardDetailScreen extends ConsumerStatefulWidget {
  const CardDetailScreen({super.key, required this.cardId});

  final String cardId;

  @override
  ConsumerState<CardDetailScreen> createState() => _CardDetailScreenState();
}

class _CardDetailScreenState extends ConsumerState<CardDetailScreen> {
  @override
  void initState() {
    super.initState();
    // 화면을 만든 뒤에 본 정보에 쌓습니다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(viewedProvider.notifier).record(widget.cardId);
      ref.read(cardApiProvider).markViewed(widget.cardId);
    });
  }

  @override
  Widget build(BuildContext context) {
    // 목록에서 받아 둔 카드를 먼저 보여 주고, 상세(본문)가 오면 바꿉니다.
    final detail = ref.watch(cardDetailProvider(widget.cardId));
    final card = detail.value ?? knownCard(widget.cardId);
    if (card == null) {
      return Scaffold(
        backgroundColor: AppColors.card,
        appBar: SubBar(),
        body: detail.hasError
            ? LoadFailed(
                onRetry: () =>
                    ref.invalidate(cardDetailProvider(widget.cardId)),
              )
            : const Loading(),
      );
    }
    final library = ref.watch(libraryProvider);
    final loggedIn = ref.watch(sessionProvider).loggedIn;
    final liked = loggedIn && library.liked.contains(card.id);
    final saved = loggedIn && library.bookmarked(card.id);

    return Scaffold(
      backgroundColor: AppColors.card,
      appBar: SubBar(
        actions: [MoreMenu(actions: shareAndReport(context, card))],
      ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          // 대표 그림은 화면 폭 가득(390×219). 그림이 없는 카드는 자리를 비우지 않습니다.
          if (card.imageUrl != null)
            AspectRatio(
              aspectRatio: 390 / 219,
              child: CardImage(
                card,
                aspectRatio: 390 / 219,
                borderRadius: BorderRadius.zero,
              ),
            ),
          if (card.imageUrl != null && card.imageCredit != null)
            Align(
              alignment: Alignment.centerLeft,
              child: CardImageCredit(
                card.imageCredit!,
                padding: const EdgeInsets.fromLTRB(16, 7, 16, 0),
                color: CardImageCredit.heroColor,
                camera: true,
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  keepAll(card.title),
                  style: ts(
                    25,
                    weight: FontWeight.w800,
                    height: 1.3,
                    spacing: -0.5,
                  ),
                ),
                const SizedBox(height: 6),
                // 분야 칩은 왼쪽, 조회수·좋아요는 오른쪽 한 줄.
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        card.categoryLine,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(
                          11,
                          weight: FontWeight.w700,
                          color: AppColors.mintDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Stat.views(card.views),
                    const SizedBox(width: 7),
                    Stat.likes(card.likes),
                  ],
                ),
                const SizedBox(height: 12),
                SummaryBlock(card.summary, large: true),
                const SizedBox(height: 12),
                MarkdownBody(
                  card.bodyText,
                  cardId: card.id,
                  images: card.images,
                ),
                // 캔버스는 광고에 위 10·아래 14 margin이지만, 앞 문단의 아래 margin 16과 겹쳐
                // (margin collapse) 보이는 간격은 위 16(문단 끝 여백이 그대로)·아래 14입니다.
                const AdSlot('광고 · 네이티브 (본문과 출처 사이)', height: 150),
                const SizedBox(height: 14),
                // 목록에서 받은 카드에는 출처가 없어, 상세가 오기 전에는 개수를 세지 않습니다.
                _SectionTitle(
                  detail.hasValue ? '참고한 출처 ${card.sources.length}' : '참고한 출처',
                  label: detail.hasValue ? '글' : null,
                ),
                const SizedBox(height: 6),
                if (!detail.hasValue)
                  detail.hasError
                      ? LoadFailed(
                          onRetry: () =>
                              ref.invalidate(cardDetailProvider(widget.cardId)),
                        )
                      : const Loading(),
                for (final s in card.sources) _SourceRow(s),
                if (card.photoCredits.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  _SectionTitle(
                    '사진 출처',
                    label: '사진 ${card.photoCredits.length}',
                  ),
                  const SizedBox(height: 6),
                  if (card.imageUrl != null && card.imageCredit != null)
                    _PhotoRow(card.imageCredit!, '대표 사진', card.imageUrl),
                  for (final i in card.images)
                    if (i.credit != null) _PhotoRow(i.credit!, '본문 사진', i.url),
                ],
                const SizedBox(height: 10),
                Text(
                  card.photoCredits.isEmpty
                      ? '이 글은 위 출처를 바탕으로 AI가 정리했어요. 오류가 있으면 신고해 주세요.'
                      : '이 글은 위 출처를 바탕으로 AI가 정리했어요. 오류가 있으면 신고해 주세요. 사진은 각 저작자의 라이선스를 따라요.',
                  style: ts(11.5, color: AppColors.secondary, height: 1.6),
                ),
              ],
            ),
          ),
        ],
      ),
      // 좋아요·북마크·공유 막대 아래, 화면 맨 밑에 작은 배너가 고정됩니다.
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(
              color: AppColors.card,
              border: Border(top: BorderSide(color: AppColors.barLine)),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
              child: Row(
                children: [
                  _Action(
                    label: '좋아요',
                    icon: liked ? AppIcons.heartF : AppIcons.heart,
                    colors: liked
                        ? (
                            AppColors.likeBackground,
                            AppColors.like,
                            AppColors.likeText,
                          )
                        : null,
                    onTap: () => toggleLike(context, ref, card.id),
                  ),
                  const SizedBox(width: 8),
                  _Action(
                    label: '북마크',
                    icon: saved ? AppIcons.bmF : AppIcons.bm,
                    colors: saved
                        ? (
                            AppColors.bookmarkBackground,
                            AppColors.bookmark,
                            AppColors.bookmarkText,
                          )
                        : null,
                    onTap: () => bookmark(context, ref, card.id),
                  ),
                  const SizedBox(width: 8),
                  _Action(
                    label: '공유',
                    icon: AppIcons.share,
                    onTap: () => shareCard(card),
                  ),
                ],
              ),
            ),
          ),
          const FixedBannerAd(),
        ],
      ),
    );
  }
}

/// 구역 제목(15/w900)과 오른쪽 옆의 작은 개수 라벨(12/#5E7179).
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {this.label});

  final String title;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(title, style: ts(15, weight: FontWeight.w900)),
        if (label != null) ...[
          const SizedBox(width: 6),
          Text(label!, style: ts(12, color: AppColors.secondary)),
        ],
      ],
    );
  }
}

/// "사진 출처" 한 줄: 작은 사진 자리, 작가, 라이선스.
class _PhotoRow extends StatelessWidget {
  const _PhotoRow(this.credit, this.label, this.url);

  final ImageCredit credit;

  /// 줄 앞에 보여 줄 사진 주소.
  final String? url;

  /// "대표 사진" 또는 "본문 사진".
  final String label;

  @override
  Widget build(BuildContext context) {
    final link = Uri.tryParse(credit.sourceUrl ?? '');
    final web =
        link != null && (link.isScheme('https') || link.isScheme('http'));
    TextStyle linkStyle(double size, FontWeight weight) => ts(
      size,
      weight: weight,
      color: AppColors.mintDark,
      decoration: web ? TextDecoration.underline : null,
    );
    return InkWell(
      onTap: web ? () => openLink(context, link) : null,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        child: Row(
          children: [
            PhotoThumb(url),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          credit.author == null
                              ? '사진 원본'
                              : '사진: ${credit.author}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: linkStyle(13, FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Pill(
                        label,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                      ),
                    ],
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
                color: AppColors.disabled,
              ),
          ],
        ),
      ),
    );
  }
}

class _SourceRow extends StatelessWidget {
  const _SourceRow(this.source);

  final CardSource source;

  @override
  Widget build(BuildContext context) {
    final required = source.tag == '필수';
    TextStyle link(double size, FontWeight weight, [Color? color]) => ts(
      size,
      weight: weight,
      color: color ?? AppColors.mintDark,
      decoration: TextDecoration.underline,
    );
    return InkWell(
      onTap: () => openSource(context, source),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 17,
              backgroundColor: required
                  ? AppColors.mintBackground
                  : AppColors.soft,
              child: Text(
                source.initial,
                style: ts(
                  12,
                  weight: FontWeight.w700,
                  color: required ? AppColors.mintDark : AppColors.secondary,
                ),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          source.name,
                          style: link(13, FontWeight.w700),
                        ),
                      ),
                      if (source.tag != null) ...[
                        const SizedBox(width: 6),
                        Pill(
                          source.tag!,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                        ),
                      ],
                    ],
                  ),
                  Text(
                    source.domain,
                    style: link(11, FontWeight.w400, AppColors.secondary),
                  ),
                ],
              ),
            ),
            const AppIcon(AppIcons.right, size: 16, color: AppColors.disabled),
          ],
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.label,
    required this.icon,
    required this.onTap,
    this.colors,
  });

  final String label;
  final IconPath icon;
  final VoidCallback onTap;

  /// 켜졌을 때의 (배경, 선, 글자).
  final (Color, Color, Color)? colors;

  @override
  Widget build(BuildContext context) {
    final (background, line, text) =
        colors ?? (AppColors.card, AppColors.line, AppColors.ink);
    return Expanded(
      child: CardBox(
        height: 40,
        color: background,
        borderColor: line,
        shadow: const [],
        onTap: onTap,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppIcon(icon, size: 19, color: text),
            const SizedBox(width: 6),
            Text(
              label,
              style: ts(
                13,
                weight: colors == null ? FontWeight.w400 : FontWeight.w700,
                color: text,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
