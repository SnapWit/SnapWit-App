import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_colors.dart';
import 'app_icons.dart';

export 'app_icons.dart';

class AppIcon extends StatelessWidget {
  const AppIcon(this.icon, {super.key, this.size = 22, this.color});

  final IconPath icon;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? IconTheme.of(context).color ?? AppColors.ink;
    return SvgPicture.string(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="${icon.viewBox}">'
      '${icon.paths.map((d) => '<path d="$d"/>').join()}</svg>',
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(tint, BlendMode.srcIn),
    );
  }
}
