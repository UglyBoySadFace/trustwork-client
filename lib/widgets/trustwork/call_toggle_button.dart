import 'package:flutter/material.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';

/// Figma `microphone-off 1` / `Speaker` variants
/// (`Active`, dark navy, black, `Unavailable`).
enum CallToggleState { active, dark, black, unavailable }

/// In-call icon toggle (mute, speaker). [CallToggleState.unavailable] or a
/// null [onPressed] ignores taps.
class CallToggleButton extends StatelessWidget {
  final TwIconData icon;
  final CallToggleState state;
  final VoidCallback? onPressed;
  final String? tooltip;
  final double size;

  const CallToggleButton({
    required this.icon,
    required this.state,
    this.onPressed,
    this.tooltip,
    this.size = 32,
    super.key,
  });

  static Color colorFor(TrustworkTokens tokens, CallToggleState state) =>
      switch (state) {
        CallToggleState.active => tokens.motifBlue,
        CallToggleState.dark => TrustworkPalette.navy,
        CallToggleState.black => tokens.black,
        CallToggleState.unavailable => tokens.neutralLight,
      };

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final enabled = onPressed != null && state != CallToggleState.unavailable;
    return IconButton(
      tooltip: tooltip,
      onPressed: enabled ? onPressed : null,
      icon: TwIcon(icon, color: colorFor(tokens, state), size: size),
    );
  }
}
