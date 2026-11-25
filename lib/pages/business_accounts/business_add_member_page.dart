import 'dart:async';

import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/contacts/contacts_cache.dart';
import 'package:fluffychat/utils/restricted_user_search.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/utils/trustwork_identity.dart';
import 'package:fluffychat/widgets/adaptive_dialogs/show_ok_cancel_alert_dialog.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/layouts/trustwork_background.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/trustwork/contact_list_row.dart';
import 'package:fluffychat/widgets/trustwork/top_fade.dart';
import 'business_widgets.dart';

/// Someone the admin can invite: a contact (named), or a bare Trustwork ID.
@immutable
class BusinessCandidate {
  final String mxid;

  /// Null for a typed Trustwork ID that isn't one of my contacts — their
  /// name stays hidden until they join.
  final String? name;

  const BusinessCandidate({required this.mxid, this.name});

  String get label => name ?? formatTrustworkId(mxid);
}

/// Who matches [query]: my contacts by name or ID and, when the query is a
/// full Trustwork number that isn't a contact, that number itself. [exclude]
/// holds people who are already in (or invited to) the account, and me.
List<BusinessCandidate> businessCandidates({
  required ContactsCache contactsCache,
  required String query,
  required Set<String> exclude,
  String? serverName,
}) {
  final term = query.trim();
  final contacts = term.isEmpty
      ? [
          for (final entry in contactsCache.entries)
            BusinessCandidate(mxid: entry.key, name: entry.value),
        ]
      : [
          for (final profile in restrictedUserSearch(contactsCache, term))
            BusinessCandidate(mxid: profile.userId, name: profile.displayName),
          // Names match the typed text; IDs are shown grouped ("420 776…"),
          // so match the digits as well.
          for (final entry in contactsCache.entries)
            if (_digits(term).length >= 3 &&
                _digits(entry.key).contains(_digits(term)) &&
                !entry.key.toLowerCase().contains(term.toLowerCase()) &&
                !entry.value.toLowerCase().contains(term.toLowerCase()))
              BusinessCandidate(mxid: entry.key, name: entry.value),
        ];
  final result =
      contacts.where((candidate) => !exclude.contains(candidate.mxid)).toList()
        ..sort(
          (a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()),
        );
  final typed = trustworkMxidFromNumber(term, serverName: serverName);
  if (typed != null &&
      !exclude.contains(typed) &&
      !contactsCache.isContact(typed)) {
    result.add(BusinessCandidate(mxid: typed));
  }
  return result;
}

String _digits(String text) => text.replaceAll(RegExp(r'\D'), '');

/// "Adding a user" (Figma `adding a user`): search my contacts or type a
/// Trustwork ID, then invite.
class BusinessAddMemberPage extends StatefulWidget {
  final int accountId;

  const BusinessAddMemberPage({required this.accountId, super.key});

  @override
  State<BusinessAddMemberPage> createState() => _BusinessAddMemberPageState();
}

class _BusinessAddMemberPageState extends State<BusinessAddMemberPage> {
  final _search = TextEditingController();

  /// Already in the account or invited; hidden from the results.
  Set<String> _existing = {};
  String? _inviting;

  @override
  void initState() {
    super.initState();
    unawaited(_loadExisting());
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadExisting() async {
    try {
      final members = await TrustworkApiService.instance.listBusinessMembers(
        widget.accountId,
      );
      if (!mounted) return;
      setState(
        () => _existing = {for (final member in members) ?member.matrixUserId},
      );
    } catch (_) {
      // Best-effort: inviting an existing member is refused by the server.
    }
  }

  Future<void> _invite(BusinessCandidate candidate) async {
    final l10n = L10n.of(context);
    final confirmed = await showOkCancelAlertDialog(
      context: context,
      title: l10n.businessAddUserShort,
      message: l10n.businessAddUserConfirm(candidate.label),
      okLabel: l10n.businessAddUserShort,
      cancelLabel: l10n.cancel,
    );
    if (confirmed != OkCancelResult.ok || !mounted) return;
    setState(() => _inviting = candidate.mxid);
    try {
      await TrustworkApiService.instance.inviteBusinessMember(
        widget.accountId,
        candidate.mxid,
      );
      if (!mounted) return;
      await showOkAlertDialog(
        context: context,
        title: l10n.businessUserInvitedTitle,
        message: l10n.businessUserInvitedMessage(candidate.label),
        okLabel: l10n.ok,
      );
      if (mounted) context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _inviting = null);
      showBusinessError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final tokens = TrustworkTokens.of(context);
    final matrix = Matrix.of(context);
    final candidates = businessCandidates(
      contactsCache: matrix.contactsCache,
      query: _search.text,
      exclude: {..._existing, ?matrix.client.userID},
    );
    return TrustworkBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              ColoredBox(
                color: TopFade.colorFor(tokens),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: const Key('BusinessAddMemberSearch'),
                          controller: _search,
                          autofocus: true,
                          onChanged: (_) => setState(() {}),
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            hintText: l10n.businessSearchHint,
                            prefixIcon: const Icon(Icons.search_outlined),
                            suffixIcon: _search.text.isEmpty
                                ? null
                                : IconButton(
                                    icon: const Icon(Icons.cancel),
                                    onPressed: () => setState(_search.clear),
                                  ),
                            filled: true,
                            isDense: true,
                            border: OutlineInputBorder(
                              borderSide: BorderSide.none,
                              borderRadius: BorderRadius.circular(
                                tokens.radiusPill,
                              ),
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.close,
                        icon: const Icon(Icons.close),
                        onPressed: () => context.pop(),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: candidates.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            l10n.businessSearchEmpty,
                            key: const Key('BusinessAddMemberEmpty'),
                            textAlign: TextAlign.center,
                            style: tokens.nameList.copyWith(
                              color: tokens.neutralLight,
                            ),
                          ),
                        ),
                      )
                    : ListView.builder(
                        itemCount: candidates.length,
                        itemBuilder: (context, i) {
                          final candidate = candidates[i];
                          return ContactListRow(
                            key: ValueKey(
                              'BusinessCandidate-${candidate.mxid}',
                            ),
                            name: candidate.label,
                            unknown: candidate.name == null,
                            unknownSuffix: '',
                            avatar: Avatar(
                              name: candidate.name,
                              size: AvatarSize.list.dimension,
                              client: matrix.client,
                              identity: candidate.name == null
                                  ? AvatarIdentity.unknown
                                  : AvatarIdentity.known,
                            ),
                            preview: l10n.trustworkIdLabel(
                              formatTrustworkId(candidate.mxid),
                            ),
                            previewMaxLines: 1,
                            trailing: ContactListTrailing.none,
                            trailingAction: BusinessTextAction(
                              label: l10n.businessAddUserShort,
                              icon: Icons.person_add_alt_1_outlined,
                              onPressed: _inviting == null
                                  ? () => _invite(candidate)
                                  : null,
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
