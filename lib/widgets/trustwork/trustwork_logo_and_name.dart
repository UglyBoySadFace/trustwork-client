import 'package:flutter/material.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';

enum TrustworkLogoTone { blue, navy, white }

/// Figma `Trustwork logo and name`: shield mark + "TRUSTWORK" wordmark.
class TrustworkLogoAndName extends StatelessWidget {
  final TrustworkLogoTone tone;

  /// When false only the shield is shown.
  final bool showName;

  /// Wordmark cap height scale; the shield follows the text size.
  final double scale;

  const TrustworkLogoAndName({
    this.tone = TrustworkLogoTone.blue,
    this.showName = true,
    this.scale = 1,
    super.key,
  });

  /// Brand wordmark, intentionally not localised.
  static const String wordmark = 'TRUSTWORK';

  /// Figma keeps 11.25px between the shield outline and the wordmark. The
  /// shield glyph's 30px box already has 5px of empty space on its right
  /// (the outline ends at x=20 of 24), so the spacer is the difference.
  static const double _nameGap = 11.25 - 5;

  static Color colorFor(TrustworkTokens tokens, TrustworkLogoTone tone) =>
      switch (tone) {
        TrustworkLogoTone.blue => tokens.motifBlue,
        TrustworkLogoTone.navy => TrustworkPalette.navy,
        TrustworkLogoTone.white => tokens.white,
      };

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final color = colorFor(tokens, tone);
    final style = tokens.ui16Medium.copyWith(
      color: color,
      fontSize: tokens.ui16Medium.fontSize! * scale,
    );
    return Semantics(
      label: wordmark,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TwIcon(TwIcons.trustworkShield, color: color, size: 30 * scale),
          if (showName) ...[
            SizedBox(width: _nameGap * scale),
            ExcludeSemantics(child: Text(wordmark, style: style)),
          ],
        ],
      ),
    );
  }
}
