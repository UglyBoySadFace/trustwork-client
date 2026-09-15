import 'package:flutter/material.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';

/// Figma `QuestionMark` variants, top to bottom.
enum QuestionMarkVariant { grey, black, orangeBlackGlyph, orangeWhiteGlyph }

/// A filled disc with a bold `?`: the "unknown contact" marker. Used as the
/// avatar badge and, at avatar size, as the no-picture unknown avatar.
class QuestionMark extends StatelessWidget {
  final QuestionMarkVariant variant;
  final double size;

  const QuestionMark({
    this.variant = QuestionMarkVariant.orangeBlackGlyph,
    this.size = 28,
    super.key,
  });

  /// Glyph height relative to the disc (Figma: 69px on 96, 33px on 45).
  static const double glyphRatio = 0.72;

  static Color glyphColorFor(TrustworkTokens tokens, QuestionMarkVariant v) =>
      switch (v) {
        QuestionMarkVariant.grey || QuestionMarkVariant.black => tokens.white,
        QuestionMarkVariant.orangeBlackGlyph => TrustworkPalette.navy,
        QuestionMarkVariant.orangeWhiteGlyph =>
          TrustworkPalette.lightNavBarBottom,
      };

  static BoxDecoration decorationFor(
    TrustworkTokens tokens,
    QuestionMarkVariant v,
  ) => switch (v) {
    QuestionMarkVariant.grey => BoxDecoration(
      shape: BoxShape.circle,
      color: tokens.neutralLight,
    ),
    QuestionMarkVariant.black => BoxDecoration(
      shape: BoxShape.circle,
      color: tokens.black,
    ),
    QuestionMarkVariant.orangeBlackGlyph ||
    QuestionMarkVariant.orangeWhiteGlyph => BoxDecoration(
      shape: BoxShape.circle,
      gradient: tokens.orangeGrad,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: decorationFor(tokens, variant),
      child: Text(
        '?',
        textAlign: TextAlign.center,
        textScaler: TextScaler.noScaling,
        style: tokens.heads.copyWith(
          fontSize: size * glyphRatio,
          height: 1,
          color: glyphColorFor(tokens, variant),
        ),
      ),
    );
  }
}
