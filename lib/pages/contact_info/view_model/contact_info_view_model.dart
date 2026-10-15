import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:api_client/api_client.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/pages/my_info/view_model/my_info_view_model.dart';
import 'package:fluffychat/utils/call_history/call_history_service.dart';

@immutable
class ContactInfoState {
  final String? statusMessage;

  /// Every recent interaction with the contact, newest first. The view
  /// collapses it to [ContactInfoViewModel.collapsedRecents].
  final List<MyInfoRecent> recents;

  /// What the contact shared with us this session (ADDRESS / AGE rows), or
  /// null when they shared nothing.
  final SharedData? sharedData;

  /// Last call information: the call shown under the date heading.
  final CallHistoryEntry? call;

  const ContactInfoState({
    this.statusMessage,
    this.recents = const [],
    this.sharedData,
    this.call,
  });

  ContactInfoState copyWith({
    String? statusMessage,
    List<MyInfoRecent>? recents,
    SharedData? sharedData,
    CallHistoryEntry? call,
  }) => ContactInfoState(
    statusMessage: statusMessage ?? this.statusMessage,
    recents: recents ?? this.recents,
    sharedData: sharedData ?? this.sharedData,
    call: call ?? this.call,
  );
}

/// Contact information (Dark-7 / -9) and Last call information (Dark-6 / -8)
/// for the accepted contact [contactMxid] of the direct room [roomId]:
/// presence status, client-derived recents and the data they shared.
class ContactInfoViewModel extends ValueNotifier<ContactInfoState> {
  final Client client;
  final String roomId;
  final String contactMxid;
  final CallHistoryService callHistory;

  /// Last call information: the call to show; null = the room's latest call.
  final String? callId;

  /// Reads what [contactMxid] shared with us (the session's
  /// `DataSharingService.receivedFrom`).
  final SharedData? Function(String mxid)? receivedData;

  static const int collapsedRecents = 5;

  final List<StreamSubscription> _subs = [];
  bool _disposed = false;

  ContactInfoViewModel({
    required this.client,
    required this.roomId,
    required this.contactMxid,
    required this.callHistory,
    this.callId,
    this.receivedData,
  }) : super(ContactInfoState(sharedData: receivedData?.call(contactMxid))) {
    _subs
      ..add(callHistory.watch().listen((_) => _update()))
      ..add(client.onSync.stream.listen((_) => _update()))
      ..add(
        client.onPresenceChanged.stream
            .where((p) => p.userid == contactMxid)
            .listen(_onPresence),
      );
    unawaited(
      client
          .fetchCurrentPresence(contactMxid)
          .then(_onPresence)
          .catchError((_) {}),
    );
    unawaited(callHistory.start());
    _update();
  }

  /// A view model frozen at [state]. For tests and goldens.
  @visibleForTesting
  ContactInfoViewModel.fixed(
    super.state, {
    required this.client,
    required this.roomId,
    required this.contactMxid,
    required this.callHistory,
  }) : callId = null,
       receivedData = null;

  void _onPresence(CachedPresence presence) {
    if (_disposed) return;
    value = value.copyWith(statusMessage: presence.statusMsg ?? '');
  }

  void _update() {
    if (_disposed) return;
    final calls = callHistory.forRoom(roomId);
    value = value.copyWith(
      recents: contactRecents(
        rooms: client.rooms,
        calls: callHistory.entries,
        contactMxid: contactMxid,
        directRoomId: roomId,
      ),
      sharedData: receivedData?.call(contactMxid),
      call: callId == null
          ? calls.firstOrNull
          : calls.where((c) => c.callId == callId).firstOrNull,
    );
  }

  /// Interactions with [contactMxid], newest first: the latest message of
  /// each joined room shared with them (their DMs as "Direct message",
  /// groups they are a joined member of as "Group chat") and every call with
  /// them (call events are covered by [calls], not by room messages).
  static List<MyInfoRecent> contactRecents({
    required Iterable<Room> rooms,
    required Iterable<CallHistoryEntry> calls,
    required String contactMxid,
    String? directRoomId,
  }) {
    final directRooms = <String>{?directRoomId};
    final items = <MyInfoRecent>[];
    for (final room in rooms) {
      if (room.membership != Membership.join || room.isSpace) continue;
      final direct = room.isDirectChat;
      if (direct) {
        if (room.directChatMatrixID != contactMxid) continue;
        directRooms.add(room.id);
      } else if (!_isJoinedMember(room, contactMxid)) {
        continue;
      }
      final event = room.lastEvent;
      if (event == null || event.type.startsWith('m.call.')) continue;
      items.add(
        MyInfoRecent(
          actionType: direct || room.id == directRoomId
              ? RecentActionType.directMessage
              : RecentActionType.groupChat,
          roomId: room.id,
          time: event.originServerTs,
          event: event,
        ),
      );
    }
    for (final call in calls) {
      if (call.peerMxid != contactMxid && !directRooms.contains(call.roomId)) {
        continue;
      }
      items.add(
        MyInfoRecent(
          actionType: call.outcome == CallOutcome.missed
              ? RecentActionType.missedCall
              : call.direction == CallHistoryDirection.outgoing
              ? RecentActionType.outgoingCall
              : RecentActionType.incomingCall,
          roomId: call.roomId,
          time: call.startedAt,
          call: call,
        ),
      );
    }
    return items..sort((a, b) => b.time.compareTo(a.time));
  }

  static bool _isJoinedMember(Room room, String mxid) =>
      room.getState(EventTypes.RoomMember, mxid)?.content['membership'] ==
      'join';

  @override
  void dispose() {
    _disposed = true;
    for (final sub in _subs) {
      unawaited(sub.cancel());
    }
    super.dispose();
  }
}
