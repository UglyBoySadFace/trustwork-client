import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:matrix/matrix.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/utils/call_history/call_history_entry.dart';
import 'package:fluffychat/utils/contact_request_room_title.dart';
import 'package:fluffychat/utils/groups/group_room_extension.dart';

export 'package:fluffychat/utils/call_history/call_history_entry.dart';

/// Loads the locally stored timeline events of [room].
typedef CallEventLoader = Future<List<Event>> Function(Room room);

/// Client-side call history of 1:1 rooms (direct chats and rooms of contact
/// requests that aren't accepted yet), derived from the
/// `m.call.invite` / `answer` / `hangup` / `reject` events that are already in
/// the local timeline store. History is never paginated from the server, so
/// calls older than the cached timeline don't appear.
///
/// Get the shared instance with [CallHistoryService.forClient], call [start]
/// (idempotent), then read [entries] / [forRoom] or listen to [watch].
/// Read-only: it never touches ringing or the VoIP session.
class CallHistoryService {
  final Client client;
  final CallEventLoader _loadEvents;
  final bool Function(Room room) _includeRoom;

  CallHistoryService(
    this.client, {
    CallEventLoader? loadEvents,
    bool Function(Room room)? includeRoom,
  }) : _loadEvents = loadEvents ?? _loadFromDatabase,
       _includeRoom = includeRoom ?? _isOneToOne;

  /// The room of a contact request isn't a direct chat until the request is
  /// accepted, but people can already call each other in it.
  static bool _isOneToOne(Room room) =>
      room.isDirectChat ||
      (room.membership == Membership.join && !room.isSpace && !room.isGroupRoom);

  static final Expando<CallHistoryService> _instances = Expando();

  /// The shared service of [client] (created on first use, not started).
  static CallHistoryService forClient(Client client) =>
      _instances[client] ??= CallHistoryService(client);

  /// How many of the newest stored events per room the initial scan reads.
  static const int scanLimit = 300;

  static const Set<String> callEventTypes = {
    EventTypes.CallInvite,
    EventTypes.CallAnswer,
    EventTypes.CallHangup,
    EventTypes.CallReject,
  };

  /// `m.call.hangup` reason of a glare loser; such calls are dropped.
  static const String replacedReason = 'replaced';

  /// An unanswered incoming call that I hung up this long after the invite
  /// rang out: the SDK ends it after 60 s, but with the reason of a user
  /// hang-up. Declining sends `m.call.reject` instead, at any time.
  static const Duration _rangOutAfter = Duration(seconds: 55);

  /// roomId → eventId → call event.
  final Map<String, Map<String, Event>> _events = {};
  final Map<String, List<CallHistoryEntry>> _byRoom = {};
  final Set<String> _scanned = {};
  final StreamController<List<CallHistoryEntry>> _controller =
      StreamController.broadcast();
  StreamSubscription<Event>? _timelineSub;
  StreamSubscription<SyncUpdate>? _syncSub;
  Future<void>? _started;
  bool _loaded = false;

  /// True once the first sync finished and the initial scan completed.
  bool get loaded => _loaded;

  /// Every known call, newest first.
  List<CallHistoryEntry> get entries =>
      _byRoom.values.expand((e) => e).toList()
        ..sort((a, b) => b.startedAt.compareTo(a.startedAt));

  /// Calls of [roomId], newest first (empty when none are known).
  List<CallHistoryEntry> forRoom(String roomId) =>
      List.unmodifiable(_byRoom[roomId] ?? const []);

  /// Missed calls of [roomId] that started after [lastSeen].
  int missedSince(String roomId, DateTime? lastSeen) =>
      (_byRoom[roomId] ?? const <CallHistoryEntry>[])
          .where(
            (e) =>
                e.isMissed &&
                (lastSeen == null || e.startedAt.isAfter(lastSeen)),
          )
          .length;

  /// Emits [entries] now and after every change.
  Stream<List<CallHistoryEntry>> watch() async* {
    yield entries;
    yield* _controller.stream;
  }

  /// Waits for the first sync, scans every 1:1 room once and subscribes to
  /// live call events. Safe to call repeatedly.
  Future<void> start() => _started ??= _start();

  Future<void> _start() async {
    _timelineSub = client.onTimelineEvent.stream.listen(_onTimelineEvent);
    _syncSub = client.onSync.stream.listen((_) => unawaited(_scanNewRooms()));
    if (client.prevBatch == null) {
      await client.onSync.stream.first;
    }
    await _scanNewRooms();
    _loaded = true;
    _emit();
  }

  Future<void> _scanNewRooms() async {
    final rooms = client.rooms
        .where((room) => !_scanned.contains(room.id) && _includeRoom(room))
        .toList();
    if (rooms.isEmpty) return;
    for (final room in rooms) {
      _scanned.add(room.id);
    }
    for (final room in rooms) {
      try {
        _ingestAll(room, await _loadEvents(room));
      } catch (e, s) {
        Logs().w('[CALLS] call history scan failed for ${room.id}', e, s);
      }
    }
    if (_loaded) _emit();
  }

  void _onTimelineEvent(Event event) {
    if (!callEventTypes.contains(event.type)) return;
    if (!_includeRoom(event.room)) return;
    _ingestAll(event.room, [event]);
    if (_loaded) _emit();
  }

  void _ingestAll(Room room, Iterable<Event> events) {
    final calls = events.where((e) => callEventTypes.contains(e.type));
    if (calls.isEmpty) return;
    final known = _events.putIfAbsent(room.id, () => {});
    for (final event in calls) {
      known[event.eventId] = event;
    }
    _byRoom[room.id] = deriveEntries(room, known.values);
  }

  void _emit() {
    if (!_controller.isClosed) _controller.add(entries);
  }

  /// Seeds [events] for [room] and marks the service loaded, without a client
  /// sync. For tests.
  @visibleForTesting
  void debugSeed(Room room, Iterable<Event> events) {
    _scanned.add(room.id);
    _ingestAll(room, events);
    _loaded = true;
    _emit();
  }

  Future<void> dispose() async {
    await _timelineSub?.cancel();
    await _syncSub?.cancel();
    await _controller.close();
  }

  static Future<List<Event>> _loadFromDatabase(Room room) async {
    final client = room.client;
    final stored = await client.database.getEventList(room, limit: scanLimit);
    final result = <Event>[];
    for (var event in stored) {
      if (event.type == EventTypes.Encrypted) {
        event =
            await client.encryption?.decryptRoomEvent(event, store: true) ??
            event;
      }
      // The Calls tab tells by the request who the call was with, and several
      // calls can push it out of the index's own, shorter scan.
      if (!room.isDirectChat) ContactRequestEventIndex.record(event);
      if (callEventTypes.contains(event.type)) result.add(event);
    }
    return result;
  }

  /// Groups the `m.call.*` [events] of [room] by `call_id` and classifies each
  /// call (newest first). Calls without an invite (history cut off) and glare
  /// losers (hung up with reason `replaced` and never answered) are skipped.
  /// Duplicate events of one call id collapse into a single entry.
  static List<CallHistoryEntry> deriveEntries(
    Room room,
    Iterable<Event> events,
  ) {
    final myId = room.client.userID;
    final groups = <String, List<Event>>{};
    for (final event in events) {
      if (!callEventTypes.contains(event.type)) continue;
      final callId = event.content.tryGet<String>('call_id');
      if (callId == null || callId.isEmpty) continue;
      groups.putIfAbsent(callId, () => []).add(event);
    }

    final result = <CallHistoryEntry>[];
    groups.forEach((callId, callEvents) {
      callEvents.sort((a, b) => a.originServerTs.compareTo(b.originServerTs));
      Event? first(String type) =>
          callEvents.where((e) => e.type == type).firstOrNull;

      final invite = first(EventTypes.CallInvite);
      if (invite == null) return;
      final answer = first(EventTypes.CallAnswer);
      final ends = callEvents
          .where(
            (e) =>
                e.type == EventTypes.CallHangup ||
                e.type == EventTypes.CallReject,
          )
          .toList();

      if (answer == null &&
          ends.any(
            (e) => e.content.tryGet<String>('reason') == replacedReason,
          )) {
        return;
      }

      final outgoing = invite.senderId == myId;
      final CallOutcome outcome;
      Duration? duration;
      if (answer != null) {
        outcome = CallOutcome.answered;
        final hangup = ends
            .where((e) => !e.originServerTs.isBefore(answer.originServerTs))
            .firstOrNull;
        if (hangup != null) {
          duration = hangup.originServerTs.difference(answer.originServerTs);
        }
      } else if (outgoing) {
        outcome = CallOutcome.cancelled;
      } else {
        final end = ends.firstOrNull;
        final reason = end?.content.tryGet<String>('reason');
        final declined =
            end != null &&
            end.senderId == myId &&
            reason != CallErrorCode.inviteTimeout.reason &&
            // Turned away by the app while I was in another call.
            reason != CallErrorCode.userBusy.reason &&
            // Turned away because the app may not use the microphone.
            reason != CallErrorCode.userMediaFailed.reason &&
            !(end.type == EventTypes.CallHangup &&
                end.originServerTs.difference(invite.originServerTs) >=
                    _rangOutAfter);
        outcome = declined ? CallOutcome.declined : CallOutcome.missed;
      }

      final peer =
          room.directChatMatrixID ??
          callEvents
              .map((e) => e.senderId)
              .where((id) => id != myId)
              .firstOrNull ??
          invite.content.tryGet<String>('invitee') ??
          '';

      result.add(
        CallHistoryEntry(
          roomId: room.id,
          peerMxid: peer,
          callId: callId,
          startedAt: invite.originServerTs,
          direction: outgoing
              ? CallHistoryDirection.outgoing
              : CallHistoryDirection.incoming,
          outcome: outcome,
          duration: duration,
        ),
      );
    });
    result.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return result;
  }
}

/// Per-room "calls last seen" timestamps (`calls_last_seen_<roomId>`, ms since
/// epoch) in [SharedPreferences], feeding [CallHistoryService.missedSince].
class CallsLastSeenStore {
  final SharedPreferences store;

  const CallsLastSeenStore(this.store);

  static String keyFor(String roomId) => 'calls_last_seen_$roomId';

  DateTime? lastSeen(String roomId) {
    final ms = store.getInt(keyFor(roomId));
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  Future<void> markSeen(String roomId, [DateTime? at]) => store.setInt(
    keyFor(roomId),
    (at ?? DateTime.now()).millisecondsSinceEpoch,
  );
}
