import 'package:flutter/material.dart';

import 'package:api_client/api_client.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/dialer/view_model/caller_identity_view_model.dart';
import 'package:fluffychat/pages/dialer/widgets/call_screen_layout.dart';
import 'package:fluffychat/pages/dialer/widgets/caller_header.dart';
import 'package:fluffychat/pages/dialer/widgets/caller_shares_card.dart';
import 'package:fluffychat/widgets/trustwork/basic_button.dart';
import 'package:fluffychat/widgets/trustwork/chat_start.dart';
import 'package:fluffychat/widgets/trustwork/decline_answer.dart';

/// Incoming, still-ringing call (Dark-2 / Light-3): caller header, what the
/// caller shares, "Request more info", the contact-only Message button and
/// Decline / Accept.
class IncomingCallView extends StatelessWidget {
  final CallerIdentity identity;
  final SharedData? sharedData;
  final VoidCallback onDecline;

  /// Null disables Accept (the double-tap guard).
  final VoidCallback? onAnswer;

  /// Null hides "Request more info".
  final VoidCallback? onRequestInfo;

  /// Decline with message. Rendered only when [offersMessage] also holds
  /// (decision C2 (a): never for strangers).
  final VoidCallback? onMessage;
  final VoidCallback? onMinimize;

  /// Extra cards directly under the caller header.
  final List<Widget> belowHeader;
  final Uri? avatarUrl;
  final Client? client;

  const IncomingCallView({
    required this.identity,
    required this.onDecline,
    required this.onAnswer,
    this.sharedData,
    this.onRequestInfo,
    this.onMessage,
    this.onMinimize,
    this.belowHeader = const [],
    this.avatarUrl,
    this.client,
    super.key,
  });

  /// Message (decline with message) exists only for incoming calls from
  /// accepted contacts.
  /// Side padding of the "Request more info" pill. Figma's `PROVIDE`
  /// (68:974) is 187.5 wide (189 outer with the stroke): 25pt padding
  /// around a 22.5pt icon, a 14pt gap and the label. With BasicButton's
  /// 20pt icon and 12pt gap, 29 gives the same outer width.
  static const double requestInfoPadding = 29;

  static bool offersMessage(CallerIdentity identity) =>
      identity.peerMxid != null && identity.isContact && !identity.isOutgoing;

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final data = sharedData;
    final onMessage = this.onMessage;
    return CallScreenLayout(
      onMinimize: onMinimize,
      header: CallerHeader(
        identity: identity,
        status: CallerHeaderStatus.incoming,
        country: data?.country,
        avatarUrl: avatarUrl,
        client: client,
      ),
      belowHeader: belowHeader,
      sharesCard:
          data != null && CallerSharesCard.rowsFor(data, l10n).isNotEmpty
          ? CallerSharesCard(data: data)
          : null,
      primaryAction: onRequestInfo == null
          ? null
          : BasicButton(
              key: const Key('IncomingCallRequestInfo'),
              label: l10n.requestMoreInfo,
              onPressed: onRequestInfo,
              horizontalPadding: requestInfoPadding,
            ),
      secondaryAction: onMessage != null && offersMessage(identity)
          ? Tooltip(
              message: l10n.declineWithMessage,
              child: ChatStart(
                key: const Key('IncomingCallMessage'),
                caption: true,
                onPressed: onMessage,
              ),
            )
          // A business caller who is not a contact yet: the design
          // (1583:25814) keeps Message in place, greyed — no messages
          // before the request is accepted.
          : identity.business != null && !identity.isOutgoing
          ? const ChatStart(
              key: Key('IncomingCallMessage'),
              tone: ChatStartTone.grey,
              caption: true,
            )
          : null,
      controls: SizedBox(
        width: CallScreenLayout.controlsWidth,
        child: DeclineAnswer(onDecline: onDecline, onAnswer: onAnswer),
      ),
    );
  }
}
