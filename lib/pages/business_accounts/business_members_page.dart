import 'dart:async';

import 'package:flutter/material.dart';

import 'package:api_client/api_client.dart';
import 'package:go_router/go_router.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/business/business_accounts_service.dart';
import 'package:fluffychat/utils/date_time_extension.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/utils/trustwork_identity.dart';
import 'package:fluffychat/widgets/adaptive_dialogs/show_ok_cancel_alert_dialog.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/trustwork/basic_button.dart';
import 'package:fluffychat/widgets/trustwork/contact_list_row.dart';
import 'business_widgets.dart';

typedef BusinessMembersLoader =
    Future<Iterable<BusinessMember>> Function(int accountId);

/// What to call a member: their name, or the Trustwork ID while they have not
/// disclosed one (a pending invitee the admin doesn't know).
String businessMemberName(BusinessMember member) {
  if (member.displayName.isNotEmpty) return member.displayName;
  final mxid = member.matrixUserId ?? '';
  final id = formatTrustworkId(mxid);
  return id.isEmpty ? mxid : id;
}

String businessMemberRole(L10n l10n, BusinessMember member) =>
    member.role == BusinessAccountsService.roleAdmin
    ? l10n.businessRoleAdmin
    : l10n.businessRoleRegular;

/// "People in business account" (Figma `people in the account`): pending
/// invitations first, then the members. Admin only.
class BusinessMembersPage extends StatefulWidget {
  final int accountId;

  /// Test seam; defaults to the middleware.
  final BusinessMembersLoader? loadMembers;

  const BusinessMembersPage({
    required this.accountId,
    this.loadMembers,
    super.key,
  });

  @override
  State<BusinessMembersPage> createState() => _BusinessMembersPageState();
}

class _BusinessMembersPageState extends State<BusinessMembersPage> {
  List<BusinessMember>? _members;
  String? _error;

  /// MXIDs with a cancel-invite in flight.
  final Set<String> _busy = {};

  String get _basePath => '$businessAccountsPath/${widget.accountId}/people';

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final load =
          widget.loadMembers ??
          TrustworkApiService.instance.listBusinessMembers;
      final members = (await load(widget.accountId)).toList();
      if (mounted) setState(() => _members = members);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = businessErrorText(e, L10n.of(context)));
    }
  }

  /// Opens a sub-page and reloads when it comes back: it may have invited or
  /// removed someone.
  Future<void> _open(String path, {Object? extra}) async {
    await context.push(path, extra: extra);
    if (!mounted) return;
    await _load();
    // Keeps the head count on the detail page in step.
    unawaited(BusinessAccountsService.instance.refresh().catchError((_) {}));
  }

  Future<void> _cancelInvite(BusinessMember member) async {
    final l10n = L10n.of(context);
    final mxid = member.matrixUserId;
    if (mxid == null) return;
    final confirmed = await showOkCancelAlertDialog(
      context: context,
      title: l10n.businessCancelInvite,
      message: l10n.businessCancelInviteMessage(businessMemberName(member)),
      okLabel: l10n.businessCancelInviteYes,
      cancelLabel: l10n.cancel,
      isDestructive: true,
    );
    if (confirmed != OkCancelResult.ok || !mounted) return;
    setState(() => _busy.add(mxid));
    try {
      await TrustworkApiService.instance.removeBusinessMember(
        widget.accountId,
        mxid,
      );
      await _load();
    } catch (e) {
      if (mounted) showBusinessError(context, e);
    } finally {
      if (mounted) setState(() => _busy.remove(mxid));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final members = _members;
    return BusinessScaffold(
      title: l10n.businessPeopleTitle,
      child: members == null
          ? BusinessLoadState(error: _error, onRetry: _load)
          : _content(context, members),
    );
  }

  Widget _content(BuildContext context, List<BusinessMember> members) {
    final l10n = L10n.of(context);
    final tokens = TrustworkTokens.of(context);
    final client = Matrix.of(context).client;
    final invited = members
        .where((m) => m.status == BusinessAccountsService.memberInvited)
        .toList();
    final joined = members
        .where((m) => m.status == BusinessAccountsService.memberJoined)
        .toList();

    Widget row(BusinessMember member, {required bool pending}) {
      final name = businessMemberName(member);
      final role = businessMemberRole(l10n, member);
      final mxid = member.matrixUserId ?? '';
      return ContactListRow(
        key: ValueKey('BusinessMember-$mxid'),
        name: name,
        // Not a contact (yet): no profile picture is shown for them.
        unknown: member.displayName.isEmpty,
        unknownSuffix: '',
        avatar: Avatar(
          name: member.displayName.isEmpty ? null : name,
          size: AvatarSize.list.dimension,
          client: client,
          identity: member.displayName.isEmpty
              ? AvatarIdentity.unknown
              : AvatarIdentity.known,
        ),
        preview: pending
            ? null
            : l10n.businessMemberAddedLine(
                role,
                (member.joinedAt ?? member.invitedAt)
                    .toLocal()
                    .localizedTimeShort(context),
              ),
        // The action sits under the text, not beside it: at the app's row
        // text size a Trustwork ID and "Cancel invite" don't fit on one line.
        previewOverride: pending
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.businessMemberInvitedLine(
                      role,
                      member.invitedAt.toLocal().localizedTime(context),
                    ),
                  ),
                  BusinessTextAction(
                    key: ValueKey('BusinessCancelInvite-$mxid'),
                    label: l10n.businessCancelInvite,
                    icon: Icons.cancel_outlined,
                    onPressed: _busy.contains(mxid)
                        ? null
                        : () => _cancelInvite(member),
                  ),
                ],
              )
            : null,
        previewMaxLines: 2,
        trailing: ContactListTrailing.none,
        onTap: pending
            ? null
            : () => _open(
                '$_basePath/member/${Uri.encodeComponent(mxid)}',
                extra: member,
              ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        Center(
          child: BasicButton(
            key: const Key('BusinessAddUserButton'),
            label: l10n.businessAddUser,
            icon: const Icon(Icons.person_add_alt_1_outlined),
            onPressed: () => _open('$_basePath/add'),
          ),
        ),
        if (invited.isNotEmpty) ...[
          BusinessSectionHeader(l10n.businessInvitedPending),
          for (final member in invited) row(member, pending: true),
        ],
        const SizedBox(height: 24),
        for (final member in joined) row(member, pending: false),
        if (joined.isEmpty)
          Text(
            l10n.noContactsYet,
            textAlign: TextAlign.center,
            style: tokens.nameList.copyWith(color: tokens.neutralLight),
          ),
        const SizedBox(height: 32),
      ],
    );
  }
}
