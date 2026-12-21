import 'dart:async';

import 'package:flutter/material.dart';

import 'package:api_client/api_client.dart';
import 'package:collection/collection.dart';
import 'package:go_router/go_router.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/utils/voip/start_voip_call.dart';
import 'package:fluffychat/widgets/adaptive_dialogs/show_ok_cancel_alert_dialog.dart';
import 'package:fluffychat/pages/contact_info/contact_info_page.dart';
import 'package:fluffychat/utils/business/business_accounts_service.dart';
import 'package:fluffychat/utils/contact_rooms.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/trustwork/call_button.dart';
import 'package:fluffychat/widgets/trustwork/chat_start.dart';
import 'package:fluffychat/widgets/trustwork/contact_list_row.dart';
import 'package:fluffychat/widgets/trustwork/contact_settings.dart';
import 'package:fluffychat/widgets/trustwork/message_box.dart';
import 'business_members_page.dart';
import 'business_widgets.dart';

/// "Business account user" (Figma `detail of a user`): who the member is,
/// reach them, remove them. No sharing settings here — inside a business
/// account nothing personal is shared.
class BusinessMemberPage extends StatefulWidget {
  final int accountId;
  final String matrixUserId;

  /// The member as the list already has them; fetched when missing (deep
  /// link, restored route).
  final BusinessMember? initial;

  const BusinessMemberPage({
    required this.accountId,
    required this.matrixUserId,
    this.initial,
    super.key,
  });

  @override
  State<BusinessMemberPage> createState() => _BusinessMemberPageState();
}

class _BusinessMemberPageState extends State<BusinessMemberPage> {
  late BusinessMember? _member = widget.initial;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (_member == null) unawaited(_load());
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final members = await TrustworkApiService.instance.listBusinessMembers(
        widget.accountId,
      );
      final member = members.firstWhereOrNull(
        (m) => m.matrixUserId == widget.matrixUserId,
      );
      if (!mounted) return;
      if (member == null) {
        context.pop();
        return;
      }
      setState(() => _member = member);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = businessErrorText(e, L10n.of(context)));
    }
  }

  Future<void> _remove(BusinessMember member) async {
    final l10n = L10n.of(context);
    final confirmed = await showMessageBox(
      context: context,
      title: l10n.businessRemoveTitle,
      message: l10n.businessRemoveMessage(businessMemberName(member)),
      okLabel: l10n.businessRemoveYes,
    );
    if (confirmed != OkCancelResult.ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await TrustworkApiService.instance.removeBusinessMember(
        widget.accountId,
        widget.matrixUserId,
      );
      if (mounted) context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showBusinessError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final member = _member;
    return BusinessScaffold(
      title: l10n.businessMemberTitle,
      child: member == null
          ? BusinessLoadState(error: _error, onRetry: _load)
          : _content(context, member),
    );
  }

  Widget _content(BuildContext context, BusinessMember member) {
    final l10n = L10n.of(context);
    final tokens = TrustworkTokens.of(context);
    final matrix = Matrix.of(context);
    final client = matrix.client;
    final name = businessMemberName(member);
    final isMe = widget.matrixUserId == client.userID;
    // A chat exists only with accepted contacts; colleagues who aren't one
    // can't be messaged or called from here.
    final room = findContactRoom(client, widget.matrixUserId);
    final reachable =
        !isMe &&
        room != null &&
        matrix.contactsCache.isContact(widget.matrixUserId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 18),
        ContactSettings(
          mxid: widget.matrixUserId,
          name: name,
          status: businessMemberRole(l10n, member),
          client: client,
          idLabel: l10n.businessMemberPhone,
          // Shown greyed while there is no chat with them (not a contact
          // yet): the design always has both.
          leadingAction: isMe
              ? null
              : ChatStart(
                  key: const Key('BusinessMemberMessage'),
                  tone: reachable ? ChatStartTone.white : ChatStartTone.grey,
                  size: ContactInfoPage.messageSize,
                  onPressed: reachable
                      ? () => context.go('/rooms/${room.id}')
                      : null,
                ),
          trailingAction: isMe
              ? null
              : CallButton(
                  key: const Key('BusinessMemberCall'),
                  kind: CallButtonKind.start,
                  diameter: ContactInfoPage.actionSize,
                  tooltip: l10n.placeCall,
                  onPressed: reachable
                      ? () => startVoipCall(context, room)
                      : null,
                ),
        ),
        const SizedBox(height: 24),
        if (!isMe && member.role != BusinessAccountsService.roleAdmin)
          Center(
            child: BusinessDestructiveButton(
              key: const Key('BusinessRemoveMember'),
              label: l10n.businessRemoveMember,
              onPressed: _busy ? null : () => _remove(member),
            ),
          ),
        const SizedBox(height: 40),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: BusinessSectionHeader(l10n.businessCommunicationSection),
        ),
        Padding(
          key: const Key('BusinessCommunicationWip'),
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Text(
            l10n.featureInFullVersion,
            textAlign: TextAlign.center,
            style: tokens.btnNamesTxt.copyWith(
              color: ContactListRow.secondaryColorFor(tokens),
              fontSize: ContactListRow.previewFontSize,
              height: 1.3,
              letterSpacing: 0,
            ),
          ),
        ),
        const SizedBox(height: 32),
      ],
    );
  }
}
