import 'package:flutter/material.dart';

import 'package:matrix/matrix.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/chat/events/contact_request_bubble.dart';
import 'package:fluffychat/widgets/trustwork/basic_button.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';

/// The composer slot of an incoming contact request that isn't accepted yet
/// (CHAT_unknown, decision C4 (a)): the target answers here instead of
/// typing. There is no design frame; it is built from `BASIC_Button` in the
/// `decline/answer` tones.
///
/// - A text row: "Request more info" (start) and Block (end, red).
/// - A 48pt row where CHAT_verified's `msg_field` sits: Decline (red pill)
///   and Accept (green pill, the primary action), in the call screen's
///   decline/answer order.
///
/// Every control is disabled while an action is in flight, and the pill or
/// text button of that action shows a spinner. Errors still come as a snack
/// bar. Once the request is resolved (or has no `request_id`) the bar is
/// empty: the request's card in the timeline shows the outcome, and an
/// accept unlocks the composer as soon as the contacts cache knows the
/// requester (gate P1).
class PendingRequestActionBar extends StatelessWidget {
  const PendingRequestActionBar({required this.request, super.key});

  /// The `com.trustwork.contact_request` event the bar answers.
  final Event request;

  /// Height of the pill row: CHAT_verified-2's `msg_field` band.
  static const double rowHeight = 48;

  /// Height of the text row above it.
  static const double textRowHeight = 32;

  /// Gap between the two pills.
  static const double gap = 8;

  /// Inside the slot's 8px margin, so the pills start at x 16 like the
  /// composer's "+".
  static const EdgeInsets padding = EdgeInsets.symmetric(horizontal: 8);

  static const double spinnerSize = 16;

  @override
  Widget build(BuildContext context) {
    final actions = ContactRequestActions.of(request);
    return ListenableBuilder(
      listenable: actions,
      builder: (context, _) {
        if (actions.resolved != null || actions.requestId == null) {
          return const SizedBox.shrink();
        }
        return _buildBar(context, actions);
      },
    );
  }

  Widget _buildBar(BuildContext context, ContactRequestActions actions) {
    final l10n = L10n.of(context);
    final tokens = TrustworkTokens.of(context);
    final brightness = Theme.of(context).brightness;
    final busy = actions.busy;
    final inFlight = actions.inFlight;

    Widget spinner(Color color) => SizedBox.square(
      dimension: spinnerSize,
      child: CircularProgressIndicator.adaptive(
        strokeWidth: 2,
        valueColor: AlwaysStoppedAnimation(color),
      ),
    );

    Widget pill(
      String label,
      Color color,
      ContactRequestOutcome outcome,
      Future<void> Function(BuildContext) action,
    ) => Expanded(
      child: BasicButton(
        label: label,
        color: color,
        showIcon: inFlight == outcome,
        icon: spinner(tokens.white),
        onPressed: busy ? null : () => action(context),
      ),
    );

    final infoColor = BasicButton.outlinedColorFor(tokens, brightness);
    final textStyle = tokens.nameList;
    ButtonStyle textButtonStyle(Color color) => TextButton.styleFrom(
      foregroundColor: color,
      disabledForegroundColor: tokens.neutralLight,
      textStyle: textStyle,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      minimumSize: const Size(0, textRowHeight),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );

    return Padding(
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: textRowHeight,
            child: Row(
              children: [
                if (actions.loadingSheet)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: spinner(infoColor),
                  )
                else
                  TextButton.icon(
                    style: textButtonStyle(infoColor),
                    onPressed: busy
                        ? null
                        : () => actions.requestMoreInfo(context),
                    icon: TwIcon(
                      TwIcons.questionCircle,
                      size: spinnerSize,
                      color: busy ? tokens.neutralLight : infoColor,
                    ),
                    label: Text(l10n.requestMoreInfo),
                  ),
                const Spacer(),
                if (inFlight == ContactRequestOutcome.blocked)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: spinner(tokens.decline),
                  )
                else
                  TextButton(
                    style: textButtonStyle(tokens.decline),
                    onPressed: busy ? null : () => actions.block(context),
                    child: Text(l10n.block),
                  ),
              ],
            ),
          ),
          SizedBox(
            height: rowHeight,
            child: Row(
              spacing: gap,
              children: [
                pill(
                  l10n.decline,
                  tokens.decline,
                  ContactRequestOutcome.declined,
                  actions.decline,
                ),
                pill(
                  l10n.accept,
                  tokens.accept,
                  ContactRequestOutcome.accepted,
                  actions.accept,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
