import 'package:flutter/material.dart';

import 'package:flutter_svg/flutter_svg.dart';

/// A reference to a Trustwork SVG icon in `assets/icons/`.
@immutable
class TwIconData {
  final String assetPath;

  const TwIconData(this.assetPath);
}

/// Catalogue of exported Figma icons. Filled by plan 02, e.g.
/// `static const call = TwIconData('assets/icons/call.svg');`.
abstract final class TwIcons {}

/// Renders a [TwIconData] tinted with [color] (defaults to the ambient
/// [IconTheme] colour), mirroring the [Icon] API.
class TwIcon extends StatelessWidget {
  final TwIconData icon;
  final Color? color;
  final double? size;
  final String? semanticLabel;

  const TwIcon(
    this.icon, {
    this.color,
    this.size,
    this.semanticLabel,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final iconTheme = IconTheme.of(context);
    final effectiveSize = size ?? iconTheme.size ?? 24;
    final effectiveColor = color ?? iconTheme.color;
    return SvgPicture.asset(
      icon.assetPath,
      width: effectiveSize,
      height: effectiveSize,
      semanticsLabel: semanticLabel,
      colorFilter: effectiveColor == null
          ? null
          : ColorFilter.mode(effectiveColor, BlendMode.srcIn),
    );
  }
}
