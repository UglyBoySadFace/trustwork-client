import 'package:flutter/material.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';

/// Figma `Chat_start` colour variants. [grey] is the disabled state.
/// [white] is the contact page's bubble (white with a navy `+`).
enum ChatStartTone { blue, dark, black, grey, green, white }

/// Speech bubble with a white `+`, optionally captioned "Message".
/// Carries no navigation of its own: callers own [onPressed] and any gating
/// (e.g. `contactsCache.isContact`). [ChatStartTone.grey] ignores taps.
class ChatStart extends StatelessWidget {
  final ChatStartTone tone;
  final bool caption;
  final VoidCallback? onPressed;
  final double size;

  const ChatStart({
    this.tone = ChatStartTone.blue,
    this.caption = false,
    this.onPressed,
    this.size = 40,
    super.key,
  });

  static Color colorFor(TrustworkTokens tokens, ChatStartTone tone) =>
      switch (tone) {
        ChatStartTone.blue => tokens.motifBlue,
        ChatStartTone.dark => TrustworkPalette.navy,
        ChatStartTone.black => tokens.black,
        ChatStartTone.grey => tokens.neutralLight,
        ChatStartTone.green => tokens.accept,
        ChatStartTone.white => tokens.motifWhite,
      };

  static Color plusColorFor(TrustworkTokens tokens, ChatStartTone tone) =>
      tone == ChatStartTone.white ? TrustworkPalette.navy : tokens.white;

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final color = colorFor(tokens, tone);
    final enabled = onPressed != null && tone != ChatStartTone.grey;
    final l10n = L10n.of(context);
    Widget child = SizedBox.square(
      dimension: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          TwIcon(
            TwIcons.chatStartPlus,
            color: plusColorFor(tokens, tone),
            size: size,
          ),
          TwIcon(TwIcons.chatStart, color: color, size: size),
        ],
      ),
    );
    if (caption) {
      child = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          child,
          Text(
            l10n.messageAction,
            style: tokens.btnNamesTxt.copyWith(color: color),
          ),
        ],
      );
    }
    return Semantics(
      button: true,
      enabled: enabled,
      label: caption ? null : l10n.messageAction,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? onPressed : null,
        child: child,
      ),
    );
  }
}
