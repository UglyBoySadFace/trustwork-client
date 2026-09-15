import 'package:flutter/material.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';

/// Figma `TW_badge`: filled blue shield with a white check, marking a
/// Trustwork account (Bank iD verified by construction). Deliberately a
/// solid shield so it reads differently from the E2EE device-verification UI.
class TwBadge extends StatelessWidget {
  final double size;

  const TwBadge({this.size = 12, super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    return Semantics(
      label: L10n.of(context).trustworkAccount,
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          fit: StackFit.expand,
          children: [
            TwIcon(TwIcons.shieldFilled, color: tokens.motifBlue, size: size),
            TwIcon(TwIcons.shieldCheck, color: tokens.white, size: size),
          ],
        ),
      ),
    );
  }
}
