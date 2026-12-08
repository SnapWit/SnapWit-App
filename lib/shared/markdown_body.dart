/// 카드 본문의 간단한 마크다운.
///
/// - `## 소제목`
/// - `**굵게**` (형광펜)
/// - `> 글` : "알아 두세요" 상자. 이어지는 `>` 줄은 한 상자입니다.
/// - 그 밖의 줄은 문단. 표시를 하나라도 쓴 글은 첫 문단을 크게 보여 줍니다.
library;

import 'package:flutter/material.dart';

import 'widgets.dart';

enum BodyBlockKind { lead, paragraph, heading, callout }

class BodyBlock {
  const BodyBlock(this.kind, this.text);

  final BodyBlockKind kind;

  /// `**` 표시는 남아 있습니다. 상자의 여러 줄은 줄바꿈으로 잇습니다.
  final String text;
}

final _bold = RegExp(r'\*\*(.+?)\*\*');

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
    if (line.startsWith('## ')) {
      marked = true;
      blocks.add(BodyBlock(BodyBlockKind.heading, line.substring(3).trim()));
    } else {
      marked = marked || _bold.hasMatch(line);
      blocks.add(BodyBlock(BodyBlockKind.paragraph, line));
    }
  }
  closeCallout();

  if (marked &&
      blocks.isNotEmpty &&
      blocks.first.kind == BodyBlockKind.paragraph) {
    blocks[0] = BodyBlock(BodyBlockKind.lead, blocks.first.text);
  }
  return blocks;
}

/// 본문의 모양은 모두 여기에 둡니다.
abstract final class _Style {
  static const marker = Color(0xFFCFF1E4);

  static TextStyle paragraph(bool compact) => compact
      ? ts(12, color: AppColors.bodyText, height: 1.7)
      : ts(16, color: AppColors.bodyText, height: 1.75, spacing: -0.16);

  static TextStyle lead() =>
      ts(19, weight: FontWeight.w800, height: 1.55, spacing: -0.38);

  static TextStyle heading(bool compact) => compact
      ? ts(12.5, weight: FontWeight.w800, height: 1.5)
      : ts(17, weight: FontWeight.w800, height: 1.4, spacing: -0.17);

  static TextStyle callout(bool compact) =>
      ts(compact ? 11.5 : 15, height: 1.6);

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

class MarkdownBody extends StatelessWidget {
  const MarkdownBody(this.text, {super.key, this.compact = false});

  final String text;

  /// 숏츠용: 작게 쓰고, 상자는 두 줄까지만 보여 줍니다.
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
    final gap = compact ? 8.0 : 16.0;
    switch (block.kind) {
      case BodyBlockKind.paragraph:
      case BodyBlockKind.lead:
        return Padding(
          padding: EdgeInsets.only(bottom: gap),
          child: rich(
            block.kind == BodyBlockKind.lead && !compact
                ? _Style.lead()
                : _Style.paragraph(compact),
          ),
        );
      case BodyBlockKind.heading:
        if (compact) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: rich(_Style.heading(true)),
          );
        }
        return Container(
          margin: const EdgeInsets.only(top: 8, bottom: 8),
          padding: const EdgeInsets.only(left: 10),
          decoration: const BoxDecoration(
            border: Border(left: BorderSide(color: AppColors.mint, width: 4)),
          ),
          child: rich(_Style.heading(false)),
        );
      case BodyBlockKind.callout:
        return Container(
          margin: EdgeInsets.only(bottom: gap),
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
