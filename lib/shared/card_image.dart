import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models.dart';
import 'image_report.dart';
import 'card_actions.dart';
import 'widgets.dart';

/// 주소의 그림을 그립니다. [error]는 못 받았을 때 보여 줄 위젯을 만듭니다.
typedef CardImageBuilder = Widget Function(
  String url,
  WidgetBuilder placeholder,
  Widget Function(BuildContext context, Object? error) error,
);

/// 테스트에서는 네트워크를 쓰지 않도록 이 provider를 바꿉니다.
final cardImageBuilderProvider = Provider<CardImageBuilder>(
  (ref) =>
      (url, placeholder, error) => CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.cover,
        placeholder: (context, _) => placeholder(context),
        errorWidget: (context, _, e) => error(context, e),
      ),
);

/// 카드 그림. 그림이 없거나 못 받으면 카드 묶음 아이콘을 보여 줍니다.
class CardImage extends ConsumerWidget {
  const CardImage(
    this.card, {
    super.key,
    this.aspectRatio = 16 / 9,
    this.height,
    this.borderRadius = const BorderRadius.all(
      Radius.circular(AppDimens.cardRadius),
    ),
  });

  final TriviaCard card;
  final double aspectRatio;

  /// 주면 가로는 가득 채우고 높이를 고정합니다(그림은 잘라서 맞춤).
  final double? height;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 캔버스 ImgStates: 그림이 없으면 분야 색의 칸 + 카드 묶음 아이콘.
    // 값이 확인된 분야(동물, 역사)만 색을 쓰고 나머지는 기존 회색입니다.
    final (tint, tone) = switch (card.category) {
      '동물' => (AppColors.mintBackground, AppColors.mintDark),
      '역사' => (const Color(0xFFFFF1EA), const Color(0xFFD9602F)),
      _ => (AppColors.soft, AppColors.dashed),
    };
    Widget blank(BuildContext context) => ColoredBox(
      color: tint,
      child: Center(child: AppIcon(AppIcons.cards, size: 36, color: tone)),
    );
    final url = card.imageUrl;
    final image = url == null
        ? blank(context)
        : ref.watch(cardImageBuilderProvider)(url, blank, (context, error) {
            // 깨진 그림만(404·410·403) 앱을 켠 동안 카드마다 한 번 서버에 알립니다.
            ref.read(imageReporterProvider).heroFailed(card.id, error);
            return blank(context);
          });
    return ClipRRect(
      borderRadius: borderRadius,
      child: height == null
          ? AspectRatio(aspectRatio: aspectRatio, child: image)
          : SizedBox(height: height, width: double.infinity, child: image),
    );
  }
}

/// "사진 출처" 줄 앞의 작은 사진(캔버스 `.thumb`: 둥근 모서리 6, 연한 청록 그라데이션 칸).
/// 사진을 못 받거나 주소가 없으면 그라데이션 칸 그대로 둡니다.
class PhotoThumb extends ConsumerWidget {
  const PhotoThumb(this.url, {super.key, this.size = 34});

  final String? url;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget blank(BuildContext context) => const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFDCEFF1), Color(0xFFBBDDE3)],
        ),
      ),
    );
    final u = url;
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        width: size,
        height: size,
        child: u == null
            ? blank(context)
            : ref.watch(cardImageBuilderProvider)(
                u,
                blank,
                (context, _) => blank(context),
              ),
      ),
    );
  }
}

/// 그림 아래의 "사진: 작가 · 라이선스". 원본 주소가 있으면 눌러서 엽니다.
class CardImageCredit extends StatelessWidget {
  const CardImageCredit(
    this.credit, {
    super.key,
    this.padding = const EdgeInsets.symmetric(vertical: 4),
    this.color = AppColors.mintDark,
    this.camera = false,
    this.weight = FontWeight.w800,
  });

  final ImageCredit credit;
  final EdgeInsets padding;
  final Color color;

  /// 카메라 아이콘을 앞에 붙입니다(대표 사진 아래 줄).
  final bool camera;
  final FontWeight weight;

  /// 대표 사진 아래 링크의 회색.
  static const heroColor = Color(0xFF7A8C92);

  @override
  Widget build(BuildContext context) {
    final parts = [?credit.author, ?credit.license].join(' · ');
    final link = Uri.tryParse(credit.sourceUrl ?? '');
    final web =
        link != null && (link.isScheme('https') || link.isScheme('http'));
    if (parts.isEmpty && !web) return const SizedBox.shrink();
    final text = parts.isEmpty ? '사진 원본' : '사진: $parts';
    return InkWell(
      onTap: web ? () => openLink(context, link) : null,
      child: Padding(
        padding: padding,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 대표 사진 아래는 회색(#7A8C92), 본문 사진 아래는 민트.
            if (camera) ...[
              AppIcon(AppIcons.camera, size: 12, color: color),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(
                web ? '$text ↗' : text,
                style: ts(
                  10.5,
                  weight: weight,
                  color: color,
                  decoration: web ? TextDecoration.underline : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 카드 뒤에 깔리는 사진: 오른쪽 150폭, 왼쪽으로 갈수록 흐려져 글을 밀지 않습니다.
/// 사진이 없으면 아무것도 깔지 않습니다.
class CardPhotoBackdrop extends StatelessWidget {
  const CardPhotoBackdrop({super.key, required this.card, required this.child});

  final TriviaCard card;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (card.imageUrl == null) return child;
    return Stack(
      children: [
        Positioned(
          top: 0,
          bottom: 0,
          right: 0,
          width: 150,
          child: IgnorePointer(
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              // 캔버스 .th: mask linear-gradient(to right, transparent 0, #000 70%)
              shaderCallback: (rect) => const LinearGradient(
                colors: [Color(0x00000000), Color(0xFF000000)],
                stops: [0, 0.7],
              ).createShader(rect),
              child: CardImage(card, borderRadius: BorderRadius.zero),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
