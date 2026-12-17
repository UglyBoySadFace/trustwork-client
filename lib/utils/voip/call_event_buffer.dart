import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'package:matrix/matrix.dart';

/// How long [invite] may still be answered; zero or negative once it expired.
///
/// The server's `unsigned.age` is right whatever this phone's clock says, but
/// it is frozen when the event is received. Pass [receivedBefore] for an event
/// that was not received just now (one read from the database).
Duration inviteTimeLeft(Event invite, {bool receivedBefore = false}) {
  final lifetime = invite.content.tryGet<int>('lifetime') ?? 60000;
  final byClock = max(
    0,
    DateTime.now().difference(invite.originServerTs).inMilliseconds,
  );
  final age = invite.unsigned?.tryGet<int>('age');
  return Duration(
    milliseconds:
        lifetime -
        switch (age) {
          null => byClock,
          _ => receivedBefore ? max(age, byClock) : age,
        },
  );
}

/// The call events of one [Client], kept per call until the call is over.
///
/// The SDK's [VoIP] only sees what arrives while it is listening, and forgets
/// the rest. But the invite and the caller's candidates often arrive before
/// it exists (the phone rings from a push while the app has no GUI) or while
/// it is still preparing the call. This buffer exists as long as the client
/// and hands over what [VoIP] has missed, once.
///
/// It also is the memory of calls that are over, so that a late invite, push
/// or replay never makes a finished call ring again.
class CallEventBuffer {
  static final _buffers = Expando<CallEventBuffer>();

  /// The buffer of [client], created on first use. It must exist before the
  /// [VoIP] of the same client: listeners are called in the order they were
  /// added, and this one cleans up each batch before [VoIP] reads it.
  factory CallEventBuffer.of(Client client) =>
      _buffers[client] ??= CallEventBuffer._(client);

  /// Stops listening to [client], after a logout.
  static void release(Client client) {
    _buffers[client]?._dispose();
    _buffers[client] = null;
  }

  CallEventBuffer._(this._client) {
    _subscription = _client.onCallEvents.stream.listen(_onBatch);
  }

  void _dispose() => _subscription.cancel();

  static const _maxCalls = 5;
  static const _maxEventsPerCall = 50;
  static const _maxOver = 50;

  final Client _client;
  late final StreamSubscription<List<BasicEventWithSender>> _subscription;

  // Both in order of arrival.
  final _calls = <String, _BufferedCall>{};
  final _over = <String, bool>{};

  // Batches we fed to the SDK ourselves; they pass through [_onBatch] again.
  final _handedOver = Set<List<BasicEventWithSender>>.identity();

  // The event that ended a call for which the SDK had no session yet.
  final _lostEnds = <String, Event>{};

  bool Function(String callId)? _knowsCall;

  /// Called when a call stops ringing for a reason that came from the server
  /// or a push. `missed` is true when the caller gave up before any answer.
  void Function(String callId, {required bool missed})? onCallOver;

  /// Whether [callId] was answered, declined or ended, on any device.
  bool isOver(String callId) => _over.containsKey(callId);

  /// Whether the caller of [callId] gave up before it was answered.
  bool wasMissed(String callId) => _over[callId] ?? false;

  /// The room of a call that is buffered here.
  String? roomIdOf(String callId) => _calls[callId]?.roomId;

  /// When the invite of a call that is buffered here expires.
  DateTime? expiryOf(String callId) => _calls[callId]?.expiresAt;

  /// Remembers that [callId] must not ring (again). The first reason counts:
  /// a hangup after an answer is not a missed call.
  void markOver(String callId, {bool missed = false}) {
    _calls.remove(callId);
    if (_over.containsKey(callId)) return;
    _over[callId] = missed;
    if (_over.length > _maxOver) _over.remove(_over.keys.first);
    onCallOver?.call(callId, missed: missed);
  }

  /// Tells the buffer that a [VoIP] is listening. [knowsCall] says whether
  /// that has a session for a call id; the SDK drops events of other calls.
  void connect(bool Function(String callId) knowsCall) =>
      _knowsCall = knowsCall;

  /// The [VoIP] of [connect] no longer handles calls.
  void disconnect() => _knowsCall = null;

  /// Feeds every call that [VoIP] has not seen into the SDK. Each call is one
  /// batch because the SDK handles only the events of one batch in order. The
  /// call [first] comes before those that arrived earlier.
  void replay({String? first}) {
    _removeExpired();
    final calls = [
      ?_calls[first],
      for (final MapEntry(:key, :value) in _calls.entries)
        if (key != first) value,
    ];
    for (final call in calls) {
      if (call.events.first.delivered) continue;
      _handOver(call);
    }
  }

  /// Feeds the events of [callId] into the SDK that it dropped while it was
  /// still creating the session. Returns false if there were none.
  bool redeliver(String callId) {
    final call = _calls[callId];
    final lostEnd = _lostEnds.remove(callId);
    if (lostEnd != null) _feed([lostEnd]);
    return (call != null && _handOver(call)) || lostEnd != null;
  }

  /// Feeds all events of [callId] into the SDK once more, for a call that it
  /// turned away at first. Returns false if the call is not buffered.
  bool replayCall(String callId) {
    final call = _calls[callId];
    if (call == null) return false;
    for (final event in call.events) {
      event.delivered = false;
    }
    return _handOver(call);
  }

  bool _handOver(_BufferedCall call) {
    final missed = [
      for (final event in call.events)
        if (!event.delivered) event.event,
    ];
    for (final event in call.events) {
      event.delivered = true;
    }
    if (missed.isEmpty) return false;
    Logs().i('[VOIP] Replaying ${missed.length} call event(s)');
    _feed(missed);
    return true;
  }

  void _feed(List<BasicEventWithSender> batch) {
    _handedOver.add(batch);
    _client.onCallEvents.add(batch);
  }

  void _onBatch(List<BasicEventWithSender> batch) {
    if (_handedOver.remove(batch)) return;
    _removeExpired();

    // The SDK empties the whole batch when it contains one expired invite, so
    // a missed call would take the next call from the same person with it.
    // [VoIP] reads this same list after us.
    batch.removeWhere((event) {
      if (event is! Event || event.type != EventTypes.CallInvite) return false;
      final callId = event.content.tryGet<String>('call_id');
      return inviteTimeLeft(event) <= Duration.zero ||
          (callId != null && isOver(callId));
    });

    // The SDK handles these together with the invite in the same batch.
    final newCalls = <String>{};
    bool isDelivered(String callId) =>
        _knowsCall != null &&
        (newCalls.contains(callId) || _knowsCall!(callId));

    for (final event in batch) {
      // To-device events and com.famedly.* are group calls.
      if (event is! Event || !event.type.startsWith(_callEventTypes)) continue;
      final callId = event.content.tryGet<String>('call_id');
      if (callId == null) continue;

      if (event.type == EventTypes.CallInvite) {
        // Replaying our own outgoing call would ring on this phone.
        if (event.senderId == _client.userID) continue;
        _calls[callId] ??= _BufferedCall(
          event.room.id,
          DateTime.now().add(inviteTimeLeft(event)),
        );
        if (_calls.length > _maxCalls) _calls.remove(_calls.keys.first);
        newCalls.add(callId);
        _calls[callId]?.add(event, delivered: isDelivered(callId));
      } else if (CallConstants.callEndedEventTypes.contains(event.type)) {
        if (_knowsCall != null && !isDelivered(callId)) {
          _lostEnds[callId] = event;
          if (_lostEnds.length > _maxCalls) {
            _lostEnds.remove(_lostEnds.keys.first);
          }
        }
        markOver(
          callId,
          missed:
              event.type == EventTypes.CallHangup &&
              event.senderId != _client.userID,
        );
      } else {
        _calls[callId]?.add(event, delivered: isDelivered(callId));
      }
    }
  }

  static final _callEventTypes = RegExp(r'm\.call\.|org\.matrix\.call\.');

  void _removeExpired() {
    final now = DateTime.now();
    _calls.removeWhere((_, call) => !call.expiresAt.isAfter(now));
  }

  @visibleForTesting
  int get length => _calls.length;
}

class _BufferedCall {
  _BufferedCall(this.roomId, this.expiresAt);

  final String roomId;
  final DateTime expiresAt;
  final events = <_BufferedEvent>[];

  void add(Event event, {required bool delivered}) {
    if (events.length >= CallEventBuffer._maxEventsPerCall) return;
    events.add(_BufferedEvent(event, delivered: delivered));
  }
}

class _BufferedEvent {
  _BufferedEvent(this.event, {required this.delivered});

  final Event event;
  bool delivered;
}
