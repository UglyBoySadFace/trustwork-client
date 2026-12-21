import 'dart:async';

import 'package:flutter/material.dart';

import 'package:dio/dio.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/call_to_connect.dart';
import 'package:fluffychat/utils/contact_rooms.dart';
import 'package:fluffychat/utils/localized_exception_extension.dart';
import 'package:fluffychat/utils/restricted_user_search.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/utils/trustwork_identity.dart';
import 'package:fluffychat/utils/voip/start_voip_call.dart';
import 'package:fluffychat/widgets/adaptive_dialogs/user_dialog.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/layouts/trustwork_background.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/trustwork/contact_list_row.dart';
import 'package:fluffychat/widgets/trustwork/dialpad.dart';
import 'package:fluffychat/widgets/trustwork/top_fade.dart';
import 'package:fluffychat/widgets/trustwork/upper_navbar.dart';

enum NewConversationMode { chat, call }

/// "Who do you want to reach?": the contacts on top, a dialpad for an
/// unknown Trustwork number below, like the dialer of a regular phone app.
///
/// [NewConversationMode.call] (`/calls/new`) calls a contact, or starts
/// call-to-connect with an unknown number. [NewConversationMode.chat]
/// (`/rooms/newprivatechat/number`) opens a contact's chat, or pops with the
/// unknown number's [TrustworkDialTarget] so the new-chat page can send the
/// contact request.
///
/// A dialled Extra ID (number + two-digit suffix) reaches the same account;
/// the request and the call-to-connect carry the suffix so the callee sees
/// why. A contact reached through one of their Extra IDs just opens as the
/// contact.
class NewConversationPage extends StatefulWidget {
  final NewConversationMode mode;

  const NewConversationPage({required this.mode, super.key});

  @override
  State<NewConversationPage> createState() => _NewConversationPageState();
}

class _NewConversationPageState extends State<NewConversationPage> {
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  final _dialpad = DialpadController();
  bool _busy = false;

  bool get _call => widget.mode == NewConversationMode.call;

  @override
  void initState() {
    super.initState();
    _searchFocus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    _dialpad.dispose();
    super.dispose();
  }

  void _snack(String text) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(text)));
  }

  /// Opens the contact's chat, or calls them.
  Future<void> _openContact(String mxid, String name) async {
    final client = Matrix.of(context).client;
    final room = findContactRoom(client, mxid);
    if (room == null) {
      // No 1:1 room synced yet: the user dialog can start one.
      await UserDialog.show(
        context: context,
        profile: Profile(userId: mxid, displayName: name),
      );
      return;
    }
    if (_call) {
      await startVoipCall(context, room);
    } else {
      context.go('/rooms/${room.id}');
    }
  }

  Future<void> _onAction() async {
    final l10n = L10n.of(context);
    final matrix = Matrix.of(context);
    final target = trustworkDialTarget(_dialpad.value);
    final mxid = target?.mxid;
    if (target == null || mxid == null || mxid == matrix.client.userID) {
      _snack(l10n.invalidTrustworkNumber);
      return;
    }
    if (matrix.contactsCache.isContact(mxid)) {
      await _openContact(mxid, matrix.contactsCache.displayName(mxid) ?? '');
      return;
    }
    if (!_call) {
      // The new-chat page sends the contact request (with a first message).
      if (context.canPop()) {
        context.pop(target);
      } else {
        context.go('/rooms/newprivatechat');
      }
      return;
    }
    setState(() => _busy = true);
    try {
      final outcome = await startCallToConnect(
        matrix: matrix,
        mxid: mxid,
        extraId: target.extraId,
      );
      if (!mounted) return;
      switch (outcome) {
        case CallToConnectStarted(:final roomId):
          context.go('/rooms/$roomId');
        case CallToConnectRoomUnavailable():
          _snack(l10n.callToConnectRoomUnavailable);
        case CallToConnectBusy():
          _snack(l10n.alreadyInACall);
      }
    } on DioException catch (e) {
      if (!mounted) return;
      if (e.response?.statusCode == 409) {
        // They already sent me a request, or we are contacts and the local
        // cache is stale. Same handling as the new-chat page.
        await matrix.refreshContactsAndGroups().catchError((_) {});
        if (!mounted) return;
        if (matrix.contactsCache.isContact(mxid)) {
          _snack(l10n.alreadyConnected);
        } else {
          _snack(l10n.theyAskedYouFirst);
          context.go(incomingRequestLocation(matrix.client, mxid));
        }
      } else {
        _snack(TrustworkApiService.friendlyError(e));
      }
    } catch (e) {
      if (mounted) _snack(e.toLocalizedString(context));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final l10n = L10n.of(context);
    final matrix = Matrix.of(context);
    final query = _search.text.trim();
    final contacts = query.isEmpty
        ? [
            for (final e in matrix.contactsCache.entries)
              Profile(userId: e.key, displayName: e.value),
          ]
        : restrictedUserSearch(matrix.contactsCache, query);
    contacts.sort(
      (a, b) => (a.displayName ?? a.userId).toLowerCase().compareTo(
        (b.displayName ?? b.userId).toLowerCase(),
      ),
    );
    // The keyboard replaces the dialpad while searching.
    final showDialpad = !_searchFocus.hasFocus;

    return TrustworkBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: UpperNavBar(
          variant: UpperNavBarVariant.sectionHeadPlain,
          title: _call ? l10n.newCall : l10n.newChat,
          onBack: () => context.canPop()
              ? context.pop()
              : context.go(_call ? '/calls' : '/rooms'),
          backgroundColor: TopFade.colorFor(tokens),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: TextField(
                key: const Key('NewConversationSearch'),
                controller: _search,
                focusNode: _searchFocus,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: l10n.search,
                  prefixIcon: const Icon(Icons.search_outlined),
                  filled: true,
                  isDense: true,
                  border: OutlineInputBorder(
                    borderSide: BorderSide.none,
                    borderRadius: BorderRadius.circular(tokens.radiusPill),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text(
                _call ? l10n.selectPersonToCall : l10n.selectPersonToChat,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: tokens.neutralLight,
                ),
              ),
            ),
            Expanded(
              child: contacts.isEmpty
                  ? Center(
                      child: Text(
                        l10n.noContactsYet,
                        style: TextStyle(color: tokens.neutralLight),
                      ),
                    )
                  : ListView.builder(
                      itemCount: contacts.length,
                      itemBuilder: (context, i) {
                        final contact = contacts[i];
                        final name = contact.displayName ?? contact.userId;
                        return ContactListRow(
                          key: ValueKey('NewConversation-${contact.userId}'),
                          name: name,
                          avatar: Avatar(
                            name: name,
                            size: AvatarSize.list.dimension,
                            client: matrix.client,
                          ),
                          preview: formatTrustworkId(contact.userId),
                          previewMaxLines: 1,
                          trailing: _call
                              ? ContactListTrailing.call
                              : ContactListTrailing.none,
                          onTap: () => _openContact(contact.userId, name),
                        );
                      },
                    ),
            ),
            if (showDialpad)
              SafeArea(
                top: false,
                child: Dialpad(
                  controller: _dialpad,
                  hint: _call
                      ? l10n.enterTrustworkNumberToCall
                      : l10n.enterTrustworkNumberToChat,
                  action: _ActionButton(
                    icon: _call ? Icons.call : Icons.add_comment_outlined,
                    tooltip: _call ? l10n.placeCall : l10n.newChat,
                    busy: _busy,
                    onPressed: _onAction,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool busy;
  final VoidCallback onPressed;

  const _ActionButton({
    required this.icon,
    required this.tooltip,
    required this.busy,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    return SizedBox.square(
      dimension: 60,
      child: IconButton.filled(
        key: const Key('DialpadAction'),
        tooltip: tooltip,
        style: IconButton.styleFrom(
          backgroundColor: tokens.accept,
          foregroundColor: tokens.white,
        ),
        onPressed: busy ? null : onPressed,
        icon: busy
            ? const SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator.adaptive(strokeWidth: 2),
              )
            : Icon(icon, size: 28),
      ),
    );
  }
}
