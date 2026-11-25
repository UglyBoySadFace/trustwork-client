import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/business_accounts/business_widgets.dart';
import 'package:fluffychat/widgets/matrix.dart';

/// Renders a `com.trustwork.business_invite` card (Figma `Text message
/// copy`): "You are invited to join business account of X. Accept or decline
/// invitation here." The decision itself happens on the Linked business
/// accounts screen, which reads the invitation's live state from the
/// middleware — the card only points there.
class BusinessInviteBubble extends StatelessWidget {
  final Event event;

  const BusinessInviteBubble({required this.event, super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final theme = Theme.of(context);
    final name = event.content.tryGet<String>('business_name') ?? '';
    final invitee = event.content.tryGet<String>('invitee_matrix_id');
    final forMe = invitee == Matrix.of(context).client.userID;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            forMe
                ? l10n.businessInviteCard(name)
                : l10n.businessInviteCardSent(name),
            style: theme.textTheme.bodyMedium,
          ),
          if (forMe)
            TextButton(
              key: const Key('BusinessInviteBubbleAction'),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () => context.push(businessAccountsPath),
              child: Text(
                l10n.businessInviteCardAction,
                style: const TextStyle(decoration: TextDecoration.underline),
              ),
            ),
        ],
      ),
    );
  }
}
