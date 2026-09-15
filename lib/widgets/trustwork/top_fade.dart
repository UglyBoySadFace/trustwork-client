import 'package:flutter/material.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';

/// Figma `TOP_darkening` / `TOP_lightening`: a non-interactive band in
/// `tokens.topFade` laid over the top of a scroll view (status bar + nav bar).
///
/// The Figma frames are a flat fill at 90% opacity, not a gradient.
class TopFade extends StatelessWidget {
  final double height;

  const TopFade({required this.height, super.key});

  static const double opacity = 0.9;

  static Color colorFor(TrustworkTokens tokens) =>
      tokens.topFade.withValues(alpha: opacity);

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: SizedBox(
      height: height,
      width: double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(color: colorFor(TrustworkTokens.of(context))),
      ),
    ),
  );
}
