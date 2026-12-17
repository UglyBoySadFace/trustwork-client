import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/calls/view_model/calls_view_model.dart';
import 'package:fluffychat/utils/call_history/call_history_service.dart';
import 'package:fluffychat/utils/contact_request_room_title.dart';
import 'package:fluffychat/utils/contacts/contacts_cache.dart';
import 'package:fluffychat/utils/date_time_extension.dart';
import 'package:fluffychat/utils/trustwork_identity.dart';
import 'package:fluffychat/utils/voip/start_voip_call.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/layouts/trustwork_background.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/trustwork/contact_list_row.dart';
import 'package:fluffychat/widgets/trustwork/contact_list_switch_call.dart';
import 'package:fluffychat/widgets/trustwork/top_fade.dart';
import 'package:fluffychat/widgets/trustwork/trustwork_fab.dart';
import 'package:fluffychat/widgets/trustwork/upper_navbar.dart';
import 'package:fluffychat/widgets/view_model_builder.dart';

/// Calls tab (`/calls`): one row per 1:1 room with its latest call, from the
/// client-derived [CallHistoryService].
class CallsPage extends StatelessWidget {
  /// Overrides the client's shared service. For tests.
  final CallHistoryService? service;

  const CallsPage({super.key, @visibleForTesting this.service});

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final matrix = Matrix.of(context);
    return TrustworkBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: UpperNavBar(
          variant: UpperNavBarVariant.logo,
          backgroundColor: TopFade.colorFor(tokens),
        ),
        floatingActionButton: TrustworkFab(
          icon: Icons.add_call,
          tooltip: L10n.of(context).newCall,
          onPressed: () => context.go('/calls/new'),
        ),
        body: ViewModelBuilder<CallsViewModel>(
          create: () => CallsViewModel(
            service ?? CallHistoryService.forClient(matrix.client),
            CallsLastSeenStore(matrix.store),
          ),
          builder: (context, viewModel, _) {
            final state = viewModel.value;
            if (state.loading && state.rows.isEmpty) {
              return const Center(child: CircularProgressIndicator.adaptive());
            }
            final client = matrix.client;
            final rows = [
              for (final row in state.rows)
                if (client.getRoomById(row.roomId) case final Room room)
                  (row, room),
            ];
            if (rows.isEmpty) {
              return Center(
                child: Text(
                  L10n.of(context).noCallsYet,
                  style: tokens.nameList.copyWith(color: tokens.neutralLight),
                ),
              );
            }
            // Call events are usually the lastEvent of these rooms, so the
            // contact-request index must be scanned to spot pending strangers.
            return ValueListenableBuilder(
              valueListenable: ContactRequestEventIndex.revision,
              builder: (context, _, _) => ListView.builder(
                itemCount: rows.length,
                itemBuilder: (context, i) => _CallsRowTile(
                  row: rows[i].$1,
                  room: rows[i].$2,
                  viewModel: viewModel,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CallsRowTile extends StatelessWidget {
  final CallsRow row;
  final Room room;
  final CallsViewModel viewModel;

  const _CallsRowTile({
    required this.row,
    required this.room,
    required this.viewModel,
  });

  static String labelFor(CallHistoryEntry entry, L10n l10n) =>
      entry.outcome == CallOutcome.missed
      ? l10n.callMissed
      : entry.direction == CallHistoryDirection.outgoing
      ? l10n.callOutgoing
      : l10n.callIncoming;

  /// The number I called, when [request] is my own and they haven't accepted
  /// it: "Pending request" wouldn't tell one call from another.
  static String? _calledId(Event? request, ContactsCache cache) {
    if (request == null || request.senderId != request.room.client.userID) {
      return null;
    }
    final target = contactRequestPeer(request);
    if (target == null || cache.isContact(target)) return null;
    final id = formatTrustworkId(target);
    return id.isEmpty ? null : id;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final matrix = Matrix.of(context);
    final contactsCache = matrix.contactsCache;
    ContactRequestEventIndex.ensureScanned(room);
    // Pending incoming request (C3 (a)): no name, no picture, no message
    // content; only the call label.
    final unknown = pendingIncomingContactRequest(room, contactsCache) != null;
    final request = latestContactRequestEvent(room);
    final name = unknown
        ? ''
        : _calledId(request, contactsCache) ??
              contactRequestRoomTitle(room, contactsCache, l10n);
    final latest = row.latest;
    // A contact request can be called back in its own room, from both sides.
    final canCall =
        matrix.voipPlugin != null &&
        !room.isArchived &&
        (room.isDirectChat || request != null);

    return ContactListRow(
      key: ValueKey('CallsRow-${room.id}'),
      unknown: unknown,
      name: name,
      avatar: Avatar(
        mxContent: unknown ? null : room.avatar,
        name: unknown ? null : name,
        size: AvatarSize.list.dimension,
        client: room.client,
        identity: unknown ? AvatarIdentity.unknown : AvatarIdentity.known,
        unknownStyle: AvatarUnknownStyle.ringed,
      ),
      preview: l10n.callHistoryPreview(
        labelFor(latest, l10n),
        latest.startedAt.localizedTimeOfDay(context),
      ),
      previewMaxLines: 1,
      trailingOverride: ContactListSwitchCall(
        dateLabel: latest.startedAt.localizedTimeShort(context),
        missedCount: row.missedCount,
        onCall: canCall ? () => startVoipCall(context, room) : null,
      ),
      // Accepted contacts open Last call information (Dark-6); pending and
      // other rooms keep opening the chat.
      onTap: () {
        viewModel.openRoom(room.id);
        if (chatContactStatus(room, contactsCache) ==
            ChatContactStatus.verified) {
          context.go(
            Uri(
              path: '/calls/${room.id}',
              queryParameters: {'call': latest.callId},
            ).toString(),
          );
        } else {
          context.go('/rooms/${room.id}?from=calls');
        }
      },
    );
  }
}
