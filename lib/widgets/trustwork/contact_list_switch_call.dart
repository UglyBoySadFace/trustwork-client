import 'package:flutter/material.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/chat_list/unread_bubble.dart';
import 'package:fluffychat/widgets/trustwork/contact_list_row.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';

/// Figma `contact_list_switch_CALL`: the call-history trailing column of a
/// [ContactListRow] (pass it as `trailingOverride`). The last call's
/// [dateLabel] on top; below it the blue missed-call pill (when
/// [missedCount] > 0) and a faint handset that places a call via [onCall].
class ContactListSwitchCall extends StatelessWidget {
  final String dateLabel;
  final int missedCount;

  /// Starts a call; null renders the handset without a tap target.
  final VoidCallback? onCall;

  const ContactListSwitchCall({
    required this.dateLabel,
    this.missedCount = 0,
    this.onCall,
    super.key,
  });

  static const double handsetSize = ContactListRow.callIconSize;
  static const double handsetLightAlpha = 0.4;
  static const double spacing = 4;
  static const double pillGap = 6;

  /// Faint handset: `Dark Motif White` on dark, a faded motif blue on light.
  static Color handsetColorFor(TrustworkTokens tokens, Brightness brightness) =>
      brightness == Brightness.dark
      ? tokens.motifWhite
      : tokens.motifBlue.withValues(alpha: handsetLightAlpha);

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final handset = TwIcon(
      TwIcons.call,
      size: handsetSize,
      color: handsetColorFor(tokens, Theme.of(context).brightness),
      semanticLabel: onCall == null ? null : L10n.of(context).voiceCall,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          dateLabel,
          maxLines: 1,
          style: tokens.btnNamesTxt.copyWith(
            color: ContactListRow.secondaryColorFor(tokens),
            fontSize: ContactListRow.dateFontSize,
            letterSpacing: 0,
          ),
        ),
        const SizedBox(height: spacing),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (missedCount > 0) ...[
              UnreadBubble.count(missedCount),
              const SizedBox(width: pillGap),
            ],
            onCall == null
                ? handset
                : InkResponse(
                    key: const Key('ContactListSwitchCallHandset'),
                    onTap: onCall,
                    radius: handsetSize,
                    child: handset,
                  ),
          ],
        ),
      ],
    );
  }
}
