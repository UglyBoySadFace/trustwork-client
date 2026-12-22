import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:matrix/matrix.dart';

import 'package:fluffychat/utils/call_history/call_history_service.dart';
import 'package:fluffychat/utils/hidden_chats.dart';

enum RecentActionType {
  directMessage,
  groupChat,
  missedCall,
  outgoingCall,
  incomingCall,
}

/// One RECENTS row. [event] is set for message rows, [call] for call rows;
/// the view localizes the preview (and hides it for pending requests).
@immutable
class MyInfoRecent {
  final RecentActionType actionType;
  final String roomId;
  final DateTime time;
  final Event? event;
  final CallHistoryEntry? call;

  const MyInfoRecent({
    required this.actionType,
    required this.roomId,
    required this.time,
    this.event,
    this.call,
  });
}

@immutable
class MyInfoState {
  final bool loading;
  final String mxid;
  final String displayName;
  final Uri? avatarUrl;
  final String? statusMessage;

  /// Phone number connected at sign-up (`GET /me`), if known.
  final String? phone;
  final List<MyInfoRecent> recents;

  const MyInfoState({
    required this.mxid,
    required this.displayName,
    this.loading = true,
    this.avatarUrl,
    this.statusMessage,
    this.phone,
    this.recents = const [],
  });

  MyInfoState copyWith({
    bool? loading,
    String? displayName,
    Uri? avatarUrl,
    bool clearAvatar = false,
    String? statusMessage,
    List<MyInfoRecent>? recents,
  }) => MyInfoState(
    mxid: mxid,
    loading: loading ?? this.loading,
    displayName: displayName ?? this.displayName,
    avatarUrl: clearAvatar ? null : avatarUrl ?? this.avatarUrl,
    statusMessage: statusMessage ?? this.statusMessage,
    phone: phone,
    recents: recents ?? this.recents,
  );
}

/// My Info tab: own profile (display name, avatar, presence status) and the
/// latest activity across calls and rooms.
class MyInfoViewModel extends ValueNotifier<MyInfoState> {
  final Client client;
  final CallHistoryService callHistory;

  /// BankID name from the middleware; wins over the Matrix profile.
  final String? trustworkDisplayName;

  /// Phone number from the middleware.
  final String? trustworkPhone;

  static const int recentsLimit = 5;

  final List<StreamSubscription> _subs = [];

  MyInfoViewModel({
    required this.client,
    required this.callHistory,
    this.trustworkDisplayName,
    this.trustworkPhone,
  }) : super(
         MyInfoState(
           mxid: client.userID ?? '',
           phone: trustworkPhone,
           displayName:
               trustworkDisplayName ??
               client.userID?.localpart ??
               client.userID ??
               '',
         ),
       ) {
    _subs
      ..add(callHistory.watch().listen((_) => _updateRecents()))
      ..add(client.onSync.stream.listen((_) => _updateRecents()));
    final userId = client.userID;
    if (userId != null) {
      _subs.add(
        client.onPresenceChanged.stream
            .where((p) => p.userid == userId)
            .listen(_onPresence),
      );
      unawaited(
        client
            .fetchCurrentPresence(userId)
            .then(_onPresence)
            .catchError((_) {}),
      );
    }
    unawaited(callHistory.start());
    _updateRecents();
    unawaited(loadProfile());
  }

  /// A view model frozen at [state]: no profile, presence or recents loading.
  @visibleForTesting
  MyInfoViewModel.fixed(
    super.state, {
    required this.client,
    required this.callHistory,
  }) : trustworkDisplayName = null,
       trustworkPhone = null {
    _frozen = true;
  }

  bool _frozen = false;

  /// Also called after the avatar changed.
  Future<void> loadProfile() async {
    final userId = client.userID;
    if (userId == null || _frozen) return;
    try {
      final profile = await client.getProfileFromUserId(
        userId,
        maxCacheAge: Duration.zero,
      );
      if (_disposed) return;
      value = value.copyWith(
        loading: false,
        displayName: trustworkDisplayName ?? profile.displayName,
        avatarUrl: profile.avatarUrl,
        clearAvatar: profile.avatarUrl == null,
      );
    } catch (e) {
      Logs().d('My Info: unable to load own profile', e);
      if (!_disposed) value = value.copyWith(loading: false);
    }
  }

  void _onPresence(CachedPresence presence) {
    if (_disposed) return;
    value = value.copyWith(statusMessage: presence.statusMsg ?? '');
  }

  void _updateRecents() {
    if (_disposed) return;
    value = value.copyWith(
      recents: mergeRecents(
        rooms: client.rooms.where((room) => !isChatHidden(room)),
        calls: callHistory.entries,
      ),
    );
  }

  /// Latest message of each joined room (DMs and groups; call events are
  /// covered by [calls]) merged with the call history, newest first.
  static List<MyInfoRecent> mergeRecents({
    required Iterable<Room> rooms,
    required Iterable<CallHistoryEntry> calls,
    int limit = recentsLimit,
  }) {
    final items = <MyInfoRecent>[
      for (final room in rooms)
        if (room.membership == Membership.join && !room.isSpace)
          if (room.lastEvent case final Event event)
            if (!event.type.startsWith('m.call.'))
              MyInfoRecent(
                actionType: room.isDirectChat
                    ? RecentActionType.directMessage
                    : RecentActionType.groupChat,
                roomId: room.id,
                time: event.originServerTs,
                event: event,
              ),
      for (final call in calls)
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
    ]..sort((a, b) => b.time.compareTo(a.time));
    return items.take(limit).toList();
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    for (final sub in _subs) {
      unawaited(sub.cancel());
    }
    super.dispose();
  }
}
