/// Who placed a call, seen from the local user.
enum CallHistoryDirection { incoming, outgoing }

/// How a 1:1 call ended, derived from its `m.call.*` events.
enum CallOutcome {
  /// An `m.call.answer` exists.
  answered,

  /// Incoming, never answered, and not declined by the local user (the
  /// caller hung up / rejected, the invite timed out, the local user was in
  /// another call, or it is still ringing).
  missed,

  /// Incoming, never answered, and rejected or hung up by the local user.
  declined,

  /// Outgoing and never answered, whoever ended it.
  cancelled,
}

/// One call of a 1:1 room's local timeline, grouped by `content.call_id`.
class CallHistoryEntry {
  final String roomId;

  /// The other party: the room's direct-chat partner, else the non-local
  /// sender among the call's events, else who the invite was for. May be empty
  /// when unknown.
  final String peerMxid;
  final String callId;

  /// `originServerTs` of the (earliest) `m.call.invite`.
  final DateTime startedAt;
  final CallHistoryDirection direction;
  final CallOutcome outcome;

  /// Hangup minus answer; null unless [outcome] is answered and a hangup is
  /// known.
  final Duration? duration;

  const CallHistoryEntry({
    required this.roomId,
    required this.peerMxid,
    required this.callId,
    required this.startedAt,
    required this.direction,
    required this.outcome,
    this.duration,
  });

  bool get isMissed => outcome == CallOutcome.missed;

  @override
  String toString() =>
      'CallHistoryEntry($roomId, $callId, $direction, $outcome, $startedAt)';
}
