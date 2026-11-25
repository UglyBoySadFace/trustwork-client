import 'dart:async';

import 'package:flutter/material.dart';

import 'package:api_client/api_client.dart';
import 'package:collection/collection.dart';
import 'package:go_router/go_router.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/utils/trustwork_identity.dart';
import 'package:fluffychat/utils/voip/start_voip_call.dart';
import 'package:fluffychat/widgets/adaptive_dialogs/show_ok_cancel_alert_dialog.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/matrix.dart';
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
    final confirmed = await showOkCancelAlertDialog(
      context: context,
      title: l10n.businessRemoveTitle,
      message: l10n.businessRemoveMessage(businessMemberName(member)),
      okLabel: l10n.businessRemoveYes,
      cancelLabel: l10n.cancel,
      isDestructive: true,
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
    final room = client.getRoomById(
      client.getDirectChatFromUserId(widget.matrixUserId) ?? '',
    );
    final reachable =
        !isMe &&
        room != null &&
        matrix.contactsCache.isContact(widget.matrixUserId);

    Widget roundAction(IconData icon, String tooltip, VoidCallback onTap) =>
        IconButton.filled(
          tooltip: tooltip,
          onPressed: onTap,
          iconSize: 26,
          style: IconButton.styleFrom(
            backgroundColor: tokens.white,
            foregroundColor: tokens.infoCall,
            fixedSize: const Size.square(52),
          ),
          icon: Icon(icon),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 20),
        Text(
          name,
          textAlign: TextAlign.center,
          style: tokens.callerName.copyWith(color: tokens.onSurfaceStrong),
        ),
        const SizedBox(height: 4),
        Text(
          businessMemberRole(l10n, member),
          textAlign: TextAlign.center,
          style: tokens.btnNamesTxt.copyWith(color: tokens.neutralLight),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            if (reachable)
              roundAction(
                Icons.chat_bubble_outline,
                l10n.newChat,
                () => context.go('/rooms/${room.id}'),
              ),
            Avatar(
              name: name,
              size: AvatarSize.big.dimension,
              client: client,
              trustworkBadge: isTrustworkUser(widget.matrixUserId),
            ),
            if (reachable)
              roundAction(
                Icons.call,
                l10n.newCall,
                () => startVoipCall(context, room),
              ),
          ],
        ),
        const SizedBox(height: 28),
        Container(
          padding: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: tokens.infoCall)),
          ),
          child: Text(
            l10n.trustworkIdLabel(formatTrustworkId(widget.matrixUserId)),
            style: tokens.nameList.copyWith(
              color: tokens.neutralLight,
              letterSpacing: 1.1,
            ),
          ),
        ),
        const SizedBox(height: 24),
        if (!isMe && member.role != 'admin')
          Center(
            child: BusinessDestructiveButton(
              key: const Key('BusinessRemoveMember'),
              label: l10n.businessRemoveMember,
              onPressed: _busy ? null : () => _remove(member),
            ),
          ),
        BusinessSectionHeader(l10n.businessCommunicationSection),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Text(
            l10n.featureInFullVersion,
            textAlign: TextAlign.center,
            style: tokens.btnNamesTxt.copyWith(
              color: tokens.neutralLight,
              fontSize: 13,
              letterSpacing: 0,
            ),
          ),
        ),
        const SizedBox(height: 32),
      ],
    );
  }
}
