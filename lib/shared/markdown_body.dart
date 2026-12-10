/// 카드 본문의 간단한 마크다운.
///
/// - `## 소제목`
/// - `**굵게**` (형광펜)
/// - `[[img:1|설명]]` : 본문 사이의 그림(상세 화면만). 설명은 생략할 수 있습니다.
/// - `> 글` : "알아 두세요" 상자. 이어지는 `>` 줄은 한 상자입니다.
/// - 그 밖의 줄은 문단. 표시를 하나라도 쓴 글은 첫 문단을 크게 보여 줍니다.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models.dart';
import '../state/api_providers.dart';
import 'card_image.dart';
import 'widgets.dart';

enum BodyBlockKind { lead, paragraph, heading, callout, image }

class BodyBlock {
  const BodyBlock(this.kind, this.text, {this.n});

  final BodyBlockKind kind;

  /// 그림 블록이 가리키는 그림 번호.
  final int? n;

  /// `**` 표시는 남아 있습니다. 상자의 여러 줄은 줄바꿈으로 잇습니다.
  final String text;
}

final _bold = RegExp(r'\*\*(.+?)\*\*');
final _image = RegExp(r'^\[\[img:(\d+)(?:\|(.*))?\]\]$');

List<BodyBlock> parseBody(String source) {
  final blocks = <BodyBlock>[];
  final callout = <String>[];
  var marked = false;
  void closeCallout() {
    final text = callout.join('\n').trim();
    if (text.isNotEmpty) blocks.add(BodyBlock(BodyBlockKind.callout, text));
    callout.clear();
  }

  for (final raw in source.split('\n')) {
    final line = raw.trim();
    if (line == '>' || line.startsWith('> ')) {
      marked = true;
      callout.add(line.substring(1).trim());
      continue;
    }
    closeCallout();
    if (line.isEmpty) continue;
    final image = _image.firstMatch(line);
    if (image != null) {
      // 그림 줄은 첫 문단 강조에 영향을 주지 않습니다.
      blocks.add(
        BodyBlock(
          BodyBlockKind.image,
          (image[2] ?? '').trim(),
          n: int.parse(image[1]!),
        ),
      );
    } else if (line.startsWith('## ')) {
      marked = true;
      blocks.add(BodyBlock(BodyBlockKind.heading, line.substring(3).trim()));
    } else {
      marked = marked || _bold.hasMatch(line);
      blocks.add(BodyBlock(BodyBlockKind.paragraph, line));
    }
  }
  closeCallout();

  final first = blocks.indexWhere((b) => b.kind != BodyBlockKind.image);
  if (marked && first >= 0 && blocks[first].kind == BodyBlockKind.paragraph) {
    blocks[first] = BodyBlock(BodyBlockKind.lead, blocks[first].text);
  }
  return blocks;
}

/// 본문의 모양은 모두 여기에 둡니다.
abstract final class _Style {
  static const marker = Color(0xFFCFF1E4);

  // 숏츠(compact)는 본문 15, 소제목 16으로 조금 작게 씁니다.
  static TextStyle paragraph(bool compact) => compact
      ? ts(15, color: AppColors.bodyText, height: 1.75, spacing: -0.15)
      : ts(16, color: const Color(0xFF243B41), height: 1.75, spacing: -0.16);

  static TextStyle lead() =>
      ts(19, weight: FontWeight.w800, height: 1.55, spacing: -0.38);

  static TextStyle heading(bool compact) => compact
      ? ts(16, weight: FontWeight.w800, height: 1.4, spacing: -0.16)
      : ts(17, weight: FontWeight.w800, height: 1.4, spacing: -0.17);

  static TextStyle callout(bool compact) => ts(compact ? 13 : 15, height: 1.6);

  static TextStyle label(bool compact) => ts(
    compact ? 10.5 : 12,
    weight: FontWeight.w800,
    color: AppColors.mintDark,
  );

  static const bold = TextStyle(
    fontWeight: FontWeight.w800,
    color: AppColors.ink,
    backgroundColor: marker,
  );
}

/// `**`로 감싼 부분만 굵게 만듭니다.
List<TextSpan> _spans(String text) {
  final spans = <TextSpan>[];
  var from = 0;
  for (final m in _bold.allMatches(text)) {
    spans
      ..add(TextSpan(text: text.substring(from, m.start)))
      ..add(TextSpan(text: m[1], style: _Style.bold));
    from = m.end;
  }
  return spans..add(TextSpan(text: text.substring(from)));
}

/// 본문 사이 그림의 모양. 디자인이 바뀌면 여기만 고칩니다.
abstract final class _ImageStyle {
  static const radius = 8.0;
  static const aspectRatio = 16 / 9;
  static const top = 4.0;
  static const bottom = 18.0;
  static const captionColor = Color(0xFF2E474D);
  static const captionSize = 12.0;
}

class MarkdownBody extends StatelessWidget {
  const MarkdownBody(
    this.text, {
    super.key,
    this.compact = false,
    this.cardId,
    this.images = const [],
  });

  final String text;

  /// 본문 그림([[img:n]])을 그릴 때 필요합니다. 숏츠(compact)에서는 그림을 그리지 않습니다.
  final String? cardId;
  final List<BodyImage> images;

  /// 숏츠용: 글자를 조금 줄이고, 상자는 두 줄까지만 보여 줍니다.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [for (final block in parseBody(text)) _block(block)],
    );
  }

  Widget _block(BodyBlock block) {
    Widget rich(TextStyle style) =>
        Text.rich(TextSpan(children: _spans(block.text)), style: style);
    final gap = compact ? 14.0 : 16.0;
    switch (block.kind) {
      case BodyBlockKind.image:
        // 숏츠이거나 번호에 맞는 그림이 없으면 건너뜁니다.
        final match = images.where((i) => i.n == block.n);
        if (compact || cardId == null || match.isEmpty) {
          return const SizedBox.shrink();
        }
        return _InlineImage(cardId!, match.first, block.text);
      case BodyBlockKind.paragraph:
      case BodyBlockKind.lead:
        return Padding(
          padding: EdgeInsets.only(
            bottom: block.kind == BodyBlockKind.lead && !compact ? 18 : gap,
          ),
          child: rich(
            block.kind == BodyBlockKind.lead
                ? _Style.lead()
                : _Style.paragraph(compact),
          ),
        );
      case BodyBlockKind.heading:
        return Container(
          // 소제목은 위 20(숏츠) / 8(상세), 아래 10(숏츠) / 8(상세).
          margin: EdgeInsets.only(
            top: compact ? 20 : 24,
            bottom: compact ? 10 : 8,
          ),
          padding: const EdgeInsets.only(left: 10),
          decoration: const BoxDecoration(
            border: Border(left: BorderSide(color: AppColors.mint, width: 4)),
          ),
          child: rich(_Style.heading(compact)),
        );
      case BodyBlockKind.callout:
        return Container(
          margin: EdgeInsets.only(top: compact ? 0 : 4, bottom: gap),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 10 : 14,
            vertical: compact ? 7 : 12,
          ),
          decoration: BoxDecoration(
            color: AppColors.mintBackground,
            border: Border.all(color: AppColors.mintLine),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('알아 두세요', style: _Style.label(compact)),
              const SizedBox(height: 2),
              Text.rich(
                TextSpan(children: _spans(block.text)),
                style: _Style.callout(compact),
                maxLines: compact ? 2 : null,
                overflow: compact ? TextOverflow.ellipsis : null,
              ),
            ],
          ),
        );
    }
  }
}

/// 본문 사이의 그림: 위 4 / 아래 18 간격, 설명과 출처는 왼쪽 정렬로 두 줄.
class _InlineImage extends ConsumerWidget {
  const _InlineImage(this.cardId, this.image, this.caption);

  final String cardId;
  final BodyImage image;
  final String caption;

  /// 깨진 본문 그림은 (카드, 번호)마다 앱을 켠 동안 한 번만 알립니다.
  static final reported = <String>{};

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget blank(BuildContext context) => const ColoredBox(
      color: AppColors.soft,
      child: Center(
        child: AppIcon(AppIcons.cards, size: 36, color: AppColors.dashed),
      ),
    );
    final photo = ref.watch(cardImageBuilderProvider)(image.url, blank, (
      context,
    ) {
      if (reported.add('$cardId/${image.n}')) {
        ref.read(cardApiProvider).reportInlineImage(cardId, image.n);
      }
      return blank(context);
    });
    return Padding(
      padding: const EdgeInsets.only(
        top: _ImageStyle.top,
        bottom: _ImageStyle.bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(_ImageStyle.radius),
            child: AspectRatio(
              aspectRatio: _ImageStyle.aspectRatio,
              child: photo,
            ),
          ),
          if (caption.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Text(
                caption,
                style: ts(
                  _ImageStyle.captionSize,
                  color: _ImageStyle.captionColor,
                  height: 1.5,
                ),
              ),
            ),
          if (image.credit != null)
            Align(
              alignment: Alignment.centerLeft,
              child: CardImageCredit(image.credit!),
            ),
        ],
      ),
    );
  }
}
