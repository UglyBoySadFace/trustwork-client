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
            SizedBox(width: 12 * scale),
            ExcludeSemantics(child: Text(wordmark, style: style)),
          ],
        ],
      ),
    );
  }
}
