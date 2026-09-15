import 'package:flutter/material.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/widgets/trustwork/call_toggle_button.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';

/// In-call toggle (mute, speaker, camera) on a disc the size of a
/// `CallButton`, so it lines up with the hang-up button.
///
/// Off: `CallToggleState.active` glyph on `info_window`. On: navy
/// (`CallToggleState.dark`) glyph on `Dark Motif White`. The Figma toggles
/// are bare glyphs; the disc keeps them legible on both gradients.
class CallControlToggle extends StatelessWidget {
  /// Trustwork glyph ([TwIcons.microphoneOff], [TwIcons.speaker]).
  final TwIconData? icon;

  /// Fallback for glyphs the icon set lacks (camera).
  final IconData? materialIcon;
  final bool on;
  final VoidCallback? onPressed;
  final String tooltip;

  const CallControlToggle({
    this.icon,
    this.materialIcon,
    required this.on,
    required this.onPressed,
    required this.tooltip,
    super.key,
  }) : assert(icon != null || materialIcon != null);

  static const double diameter = 57;
  static const double glyphSize = 26;

  static CallToggleState stateFor({required bool on, required bool enabled}) =>
      !enabled
      ? CallToggleState.unavailable
      : on
      ? CallToggleState.dark
      : CallToggleState.active;

  static Color discColorFor(TrustworkTokens tokens, {required bool on}) =>
      on ? tokens.motifWhite : tokens.infoWindow;

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final state = stateFor(on: on, enabled: onPressed != null);
    final glyph = icon;
    return Semantics(
      toggled: on,
      child: Material(
        color: discColorFor(tokens, on: on),
        shape: CircleBorder(
          side: BorderSide(color: tokens.motifBlue.withValues(alpha: 0.5)),
        ),
        clipBehavior: Clip.antiAlias,
        child: SizedBox.square(
          dimension: diameter,
          child: Center(
            child: glyph != null
                ? CallToggleButton(
                    icon: glyph,
                    state: state,
                    onPressed: onPressed,
                    tooltip: tooltip,
                    size: glyphSize,
                  )
                : IconButton(
                    tooltip: tooltip,
                    onPressed: onPressed,
                    icon: Icon(
                      materialIcon,
                      size: glyphSize,
                      color: CallToggleButton.colorFor(tokens, state),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
