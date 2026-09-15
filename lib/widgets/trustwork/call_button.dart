import 'package:flutter/material.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';

/// Figma `Call Button` variants: `Call Button`, `Call Button Accept`,
/// `Call Button Refuse`.
enum CallButtonKind { start, accept, refuse }

/// Round 57px call button with an optional caption underneath.
/// `onPressed == null` renders the disabled (greyed) state.
class CallButton extends StatelessWidget {
  final CallButtonKind kind;
  final VoidCallback? onPressed;
  final String? caption;
  final String? tooltip;
  final double diameter;

  const CallButton({
    required this.kind,
    this.onPressed,
    this.caption,
    this.tooltip,
    this.diameter = 57,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final enabled = onPressed != null;
    final (Color fill, Color glyph) = switch (kind) {
      CallButtonKind.start => (tokens.motifWhite, tokens.motifBlue),
      CallButtonKind.accept => (tokens.accept, tokens.white),
      CallButtonKind.refuse => (tokens.decline, tokens.white),
    };
    final icon = kind == CallButtonKind.refuse
        ? TwIcons.handsetDecline
        : TwIcons.call;

    Widget button = Material(
      color: enabled ? fill : tokens.neutralLight,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: SizedBox.square(
          dimension: diameter,
          child: Center(
            child: TwIcon(
              icon,
              color: enabled ? glyph : tokens.white,
              size: diameter * 0.45,
            ),
          ),
        ),
      ),
    );
    final label = caption;
    final tip = tooltip ?? label;
    if (tip != null) {
      button = Tooltip(message: tip, child: button);
    }
    if (label == null) {
      return Semantics(button: true, enabled: enabled, child: button);
    }
    return Semantics(
      button: true,
      enabled: enabled,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          button,
          const SizedBox(height: 6),
          Text(
            label,
            style: tokens.btnNamesTxt.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
