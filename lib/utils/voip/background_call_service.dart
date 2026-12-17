import 'dart:async';

import 'package:flutter/widgets.dart';

import 'package:collection/collection.dart';
import 'package:flutter_callkit_incoming/entities/entities.dart' as fci;
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/platform_infos.dart';
import 'package:fluffychat/utils/ringer_vibration.dart';
import 'package:fluffychat/utils/voip/call_event_buffer.dart';
import 'package:fluffychat/utils/voip/callkit_channel.dart';

/// What the user did with a call on the system incoming-call UI.
enum CallkitDecision { none, accepted, declined }

/// Whether [invite] (the content of an `m.call.invite`) is for a video call,
/// decided like the SDK does.
bool isVideoInvite(Map<String, Object?> invite) {
  final streams = invite.tryGetMap<String, Object?>(sdpStreamMetadataKey);
  if (streams != null) {
    return streams.values.any((s) => s is Map && s['video_muted'] != true);
  }
  final sdp = invite.tryGetMap<String, Object?>('offer')?.tryGet<String>('sdp');
  return sdp != null && sdp.contains(RegExp('^m=video', multiLine: true));
}

/// The strings for UI outside the app, where there is no [BuildContext].
/// A phone in a language we don't have must ring all the same.
Future<L10n> loadCallL10n() async {
  final locale = WidgetsBinding.instance.platformDispatcher.locale;
  return lookupL10n(
    L10n.delegate.isSupported(locale) ? locale : const Locale('en'),
  );
}

/// Whether the sync loop should run: while the app is in front, and in the
/// background only during a call, because nothing but the invite is pushed.
///
/// `hidden` is a step on the way to or from `paused`, and `detached` is the
/// mode for handling pushes without a GUI, so both are background.
bool syncWanted(AppLifecycleState? state, {required bool callActive}) =>
    callActive || state == null || state == AppLifecycleState.resumed;

/// The calls of the running app, as far as [BackgroundCallService] needs them.
abstract interface class InAppCalls {
  /// The call that is ringing, being placed or running.
  String? get currentCallId;

  /// Whether the SDK has a session for [callId].
  bool hasCall(String callId);

  /// Whether the system UI has to ring for [callId]. False when the in-app
  /// call screen does, when the call was answered, or during another call.
  bool shouldRingOutside(String callId);

  void onCallkitAccept(String callId);
  void onCallkitDecline(String callId);
  void onCallkitHangup(String callId);
}

/// Everything about calls that must work without the in-app call screen: the
/// system incoming-call UI (callkit), what the user decides there, missed-call
/// notifications, and keeping the sync loop alive during a call.
///
/// It is the only listener of callkit's events, for the life of the process.
/// [start] it as soon as there is a client. While no [InAppCalls] is attached
/// (the app was killed and a push started it without a GUI) it ends and
/// declines calls by itself; afterwards `VoipPlugin` does.
class BackgroundCallService {
  BackgroundCallService._();

  static BackgroundCallService instance = BackgroundCallService._();

  @visibleForTesting
  static void reset({bool? supported}) {
    instance._dispose();
    _supportedInTests = supported;
    instance = BackgroundCallService._();
  }

  void _dispose() {
    _events?.cancel();
    for (final timer in _accepted.values) {
      timer.cancel();
    }
    for (final callId in _ringing.keys.toList()) {
      _stopRinging(callId);
    }
    _setClient(null);
  }

  static bool? _supportedInTests;

  static bool get isSupported => _supportedInTests ?? PlatformInfos.isMobile;

  /// How long after an invite has expired its call is given up here.
  static const _grace = Duration(seconds: 5);

  Client? _client;
  InAppCalls? _inApp;
  StreamSubscription<fci.CallEvent?>? _events;
  Future<void> _restored = Future.value();

  /// Calls callkit is ringing for.
  final _ringing = <String, _RingingCall>{};

  /// Calls the user accepted on callkit, with the timer that gives up on them.
  final _accepted = <String, Timer>{};
  final _declined = <String>{};
  final _missedShown = <String>{};

  CallEventBuffer? get _buffer {
    final client = _client;
    return client == null ? null : CallEventBuffer.of(client);
  }

  /// Follows the calls of [client]. Called again after a new login.
  void start(Client client) {
    if (!isSupported) return;
    _setClient(client);
    if (_events != null) return;
    _events = FlutterCallkitIncoming.onEvent.listen(_onCallkitEvent);
    _restored = _restore();
  }

  void _setClient(Client? client) {
    if (identical(client, _client)) return;
    _buffer?.onCallOver = null;
    _client = client;
    _buffer?.onCallOver = _onCallOver;
  }

  /// Forgets [client] after a logout.
  void stop(Client client) {
    if (!identical(client, _client)) return;
    for (final callId in _ringing.keys.toList()) {
      _buffer?.markOver(callId);
    }
    _setClient(null);
  }

  /// Leaves the ringing and answering of calls to [inApp] from now on.
  void attach(Client client, InAppCalls inApp) {
    if (!isSupported) return;
    _inApp = inApp;
    start(client);
  }

  void detach(InAppCalls inApp) {
    if (identical(_inApp, inApp)) _inApp = null;
  }

  /// Completes when decisions from before this process listened are known.
  Future<void> get ready => _restored;

  /// What the user decided for [callId] on the system UI so far.
  Future<CallkitDecision> decisionFor(String callId) async {
    await _restored;
    if (_declined.contains(callId)) return CallkitDecision.declined;
    if (_accepted.containsKey(callId)) return CallkitDecision.accepted;
    return CallkitDecision.none;
  }

  /// The call the user accepted last on the system UI, until it is over.
  String? get acceptedCallId => _accepted.keys.lastOrNull;

  bool get hasActiveCall =>
      _ringing.isNotEmpty ||
      _accepted.isNotEmpty ||
      _inApp?.currentCallId != null;

  /// Whether [client] must keep syncing in the background.
  bool needsSync(Client client) => identical(client, _client) && hasActiveCall;

  /// Starts or stops the sync loop for the current lifecycle and calls.
  void refreshSync() {
    final client = _client;
    if (!isSupported || client == null) return;
    client.backgroundSync = syncWanted(
      WidgetsBinding.instance.lifecycleState,
      callActive: hasActiveCall,
    );
  }

  /// Rings for [invite], which came by push while the app is not in front.
  /// [receivedBefore]: see [inviteTimeLeft].
  Future<void> onInvitePush(
    Event invite, {
    required String callerName,
    bool receivedBefore = false,
  }) async {
    if (!isSupported) return;
    if (_client == null) start(invite.room.client);
    final callId = invite.content.tryGet<String>('call_id') ?? invite.eventId;
    if (receivedBefore) await _markOverFromHistory(invite.room, callId);
    final call = _RingingCall(
      roomId: invite.room.id,
      callerName: callerName,
      isVideo: isVideoInvite(invite.content),
      expiresAt:
          _buffer!.expiryOf(callId) ??
          DateTime.now().add(
            inviteTimeLeft(invite, receivedBefore: receivedBefore),
          ),
    );
    if (call.isExpired) _buffer!.markOver(callId, missed: true);
    if (!_buffer!.isOver(callId)) {
      await _ring(callId, call);
    } else if (_buffer!.wasMissed(callId)) {
      await _showMissed(callId, call);
    }
  }

  /// The call may have ended before this process started.
  Future<void> _markOverFromHistory(Room room, String callId) async {
    // Newest first, and the first end counts.
    final events = await room.client.database.getEventList(room, limit: 30);
    final end = events.lastWhereOrNull(
      (event) =>
          CallConstants.callEndedEventTypes.contains(event.type) &&
          event.content['call_id'] == callId,
    );
    if (end == null) return;
    _buffer!.markOver(
      callId,
      missed:
          end.type == EventTypes.CallHangup &&
          end.senderId != room.client.userID,
    );
  }

  /// Rings for a call that is only known from its push payload.
  Future<void> ring({
    required Client? client,
    required String callId,
    required String callerName,
    String? roomId,
    bool isVideo = false,
  }) async {
    if (_client == null && client != null) start(client);
    if (_buffer?.isOver(callId) ?? false) return;
    await _ring(
      callId,
      _RingingCall(
        roomId: roomId,
        callerName: callerName,
        isVideo: isVideo,
        expiresAt: DateTime.now().add(const Duration(minutes: 1)),
      ),
    );
  }

  void _startRinging(String callId, _RingingCall call) {
    _ringing[callId] = call;
    // Callkit reports its timeout, but nothing if it could not show the call.
    call.giveUp = Timer(call.timeLeft + _grace, () {
      _stopRinging(callId);
      refreshSync();
    });
  }

  _RingingCall? _stopRinging(String callId) =>
      _ringing.remove(callId)?..giveUp?.cancel();

  Future<void> _ring(String callId, _RingingCall call) async {
    if (_ringing.containsKey(callId) || _accepted.containsKey(callId)) return;
    if (_inApp?.shouldRingOutside(callId) == false) {
      Logs().i('[VOIP] Not ringing for $callId: the app handles it');
      return;
    }
    _startRinging(callId, call);
    // The hangup is not pushed; only a sync can tell that the caller gave up.
    refreshSync();
    final l10n = await loadCallL10n();
    if (!identical(_ringing[callId], call)) return;
    await CallkitChannel.show(call.toParams(callId, l10n));
    if (identical(_ringing[callId], call)) {
      unawaited(RingerVibration.start());
    } else if (_buffer?.isOver(callId) ?? false) {
      // It ended, or the app took over, while the UI was coming up.
      await endCallkit(callId);
    } else if (!_accepted.containsKey(callId)) {
      await _hideCallkit(callId);
    }
  }

  /// The caller gave up, as told by a push before the sync brings [event].
  void onHangupPush(Event event) {
    if (!isSupported) return;
    if (_client == null) start(event.room.client);
    final callId = event.content.tryGet<String>('call_id');
    if (callId == null) return;
    _buffer!.markOver(
      callId,
      missed: event.senderId != event.room.client.userID,
    );
    refreshSync();
  }

  /// The in-app call screen takes over the ringing of [callId]. Returns
  /// whether callkit was ringing for it.
  bool silenceCallkit(String callId) {
    if (_stopRinging(callId) == null) return false;
    unawaited(_hideCallkit(callId));
    return true;
  }

  Future<void> _hideCallkit(String callId) => _guard(
    () => FlutterCallkitIncoming.hideCallkitIncoming(
      fci.CallKitParams(id: callId),
    ),
  );

  /// Removes [callId] from the system UI because the call is over.
  Future<void> endCallkit(String callId) async {
    // Callkit reports the end of an unanswered call as "declined". Only a call
    // that was not over before was really declined by the user.
    _buffer?.markOver(callId);
    await _guard(() => CallkitChannel.end(callId));
  }

  /// The in-app session of [callId] has ended or was turned away as busy.
  void onSessionOver(String callId) {
    _accepted.remove(callId)?.cancel();
    _buffer?.markOver(callId);
    refreshSync();
  }

  /// Tells the user about a call they missed, unless they are in the app.
  Future<void> showMissedCall(
    String callId, {
    required String callerName,
    required bool isVideo,
  }) => _showMissed(
    callId,
    _RingingCall(
      callerName: callerName,
      isVideo: isVideo,
      expiresAt: DateTime.now(),
    ),
  );

  Future<void> _showMissed(String callId, _RingingCall call) async {
    if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      return;
    }
    if (!isSupported || !_missedShown.add(callId)) return;
    await _guard(
      () async => FlutterCallkitIncoming.showMissCallNotification(
        call.toParams(callId, await loadCallL10n()),
      ),
    );
  }

  /// A call stopped ringing: the server or a push said so, or we did.
  void _onCallOver(String callId, {required bool missed}) {
    final ringing = _stopRinging(callId);
    if (ringing != null) {
      unawaited(endCallkit(callId));
      if (_ringing.isEmpty) unawaited(RingerVibration.stop());
      if (missed) unawaited(_showMissed(callId, ringing));
    } else if (_accepted.containsKey(callId) && !_hasSession(callId)) {
      // Accepted too late. Remove callkit's "ongoing call" notification.
      _giveUpAccepted(callId);
    }
    refreshSync();
  }

  bool _hasSession(String callId) => _inApp?.hasCall(callId) ?? false;

  void _giveUpAccepted(String callId) {
    _accepted.remove(callId)?.cancel();
    if (!_hasSession(callId)) unawaited(endCallkit(callId));
    refreshSync();
  }

  void _accept(String callId, DateTime? expiresAt) {
    _accepted[callId]?.cancel();
    // Nobody can be on the line once the invite has expired.
    final timeLeft =
        expiresAt?.difference(DateTime.now()) ?? const Duration(minutes: 1);
    _accepted[callId] = Timer(
      timeLeft + _grace,
      () => _giveUpAccepted(callId),
    );
  }

  void _onCallkitEvent(fci.CallEvent? event) {
    final body = event?.body;
    final callId = body is Map ? body['id'] : null;
    if (event == null || callId is! String) return;
    final extra = _CallExtra.read((body as Map)['extra']);
    switch (event.event) {
      case fci.Event.actionCallAccept:
        Logs().i('[VOIP] callkit accept $callId');
        _stopRinging(callId);
        unawaited(RingerVibration.stop());
        if (_buffer?.isOver(callId) ?? false) {
          unawaited(endCallkit(callId));
          break;
        }
        _accept(callId, extra.expiresAt);
        _inApp?.onCallkitAccept(callId);
      case fci.Event.actionCallDecline:
        if (_buffer?.isOver(callId) ?? false) break;
        Logs().i('[VOIP] callkit decline $callId');
        _decline(callId, extra);
      case fci.Event.actionCallTimeout:
        // Not if the app has taken over, or the user answered there.
        if (_stopRinging(callId) == null) break;
        // Callkit has shown the missed-call notification.
        _missedShown.add(callId);
        unawaited(RingerVibration.stop());
        _buffer?.markOver(callId, missed: true);
      case fci.Event.actionCallEnded:
        // "Hang up" on callkit's ongoing-call notification. When we end a call
        // there, its session is already gone and it is marked as over.
        if (_hasSession(callId)) {
          _inApp?.onCallkitHangup(callId);
        } else if (!(_buffer?.isOver(callId) ?? false)) {
          // Accepted, but the app was still starting. It must not answer now.
          Logs().i('[VOIP] callkit hangup of $callId before it was answered');
          _decline(callId, extra);
        }
      default:
        return;
    }
    refreshSync();
  }

  void _decline(String callId, _CallExtra extra) {
    final roomId =
        _stopRinging(callId)?.roomId ??
        extra.roomId ??
        _buffer?.roomIdOf(callId);
    _accepted.remove(callId)?.cancel();
    unawaited(RingerVibration.stop());
    _declined.add(callId);
    _buffer?.markOver(callId);
    if (_hasSession(callId)) {
      _inApp?.onCallkitDecline(callId);
    } else {
      unawaited(_sendReject(callId, roomId));
    }
  }

  /// Declines a call the SDK does not know (yet), so the caller's phone stops.
  Future<void> _sendReject(String callId, String? roomId) async {
    final client = _client;
    if (client == null || roomId == null) return;
    try {
      await client.roomsLoading;
      // Encrypts if needed, and retries for a minute without network.
      await client.getRoomById(roomId)?.sendEvent({
        'call_id': callId,
        'party_id': client.deviceID,
        'version': voipProtoVersion,
      }, type: EventTypes.CallReject);
    } catch (e, s) {
      Logs().w('[VOIP] Unable to decline $callId', e, s);
    }
  }

  /// Picks up what happened on callkit before this process listened: events
  /// are not buffered, but the list of its calls survives. It also holds calls
  /// that were never removed because the process was killed.
  Future<void> _restore() async {
    Object? calls;
    try {
      calls = await CallkitChannel.activeCalls();
    } catch (e, s) {
      Logs().w('[VOIP] Unable to read the active callkit calls', e, s);
    }
    if (calls is! List) return;
    for (final call in calls.whereType<Map>()) {
      final callId = call['id'];
      if (callId is! String) continue;
      if (_ringing.containsKey(callId) || _accepted.containsKey(callId)) {
        continue;
      }
      final accepted = call['isAccepted'] == true;
      final extra = _CallExtra.read(call['extra']);
      final expiresAt = extra.expiresAt;
      final expired = expiresAt == null
          ? !accepted
          : !expiresAt.isAfter(DateTime.now());
      if (expired || (_buffer?.isOver(callId) ?? false)) {
        Logs().i('[VOIP] Removing stale callkit call $callId');
        await endCallkit(callId);
      } else if (accepted) {
        _accept(callId, expiresAt);
      } else {
        _startRinging(
          callId,
          _RingingCall(
            roomId: extra.roomId,
            callerName: '${call['nameCaller'] ?? ''}',
            isVideo: call['type'] == 1,
            expiresAt: expiresAt!,
          ),
        );
      }
    }
    if (hasActiveCall) refreshSync();
  }

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } catch (e, s) {
      Logs().w('[VOIP] callkit call failed', e, s);
    }
  }
}

class _RingingCall {
  _RingingCall({
    required this.callerName,
    required this.isVideo,
    required this.expiresAt,
    this.roomId,
  });

  final String? roomId;
  final String callerName;
  final bool isVideo;
  final DateTime expiresAt;
  Timer? giveUp;

  Duration get timeLeft => expiresAt.difference(DateTime.now());
  bool get isExpired => timeLeft <= Duration.zero;

  fci.CallKitParams toParams(String callId, L10n l10n) => fci.CallKitParams(
    id: callId,
    nameCaller: callerName,
    appName: 'Trustwork',
    type: isVideo ? 1 : 0,
    duration: timeLeft.inMilliseconds,
    // Android shows its own English text unless both are given.
    textAccept: l10n.accept,
    textDecline: l10n.decline,
    missedCallNotification: fci.NotificationParams(
      subtitle: l10n.callMissed,
      // Nothing handles "Call back".
      isShowCallback: false,
    ),
    callingNotification: fci.NotificationParams(
      subtitle: l10n.callInProgress,
      callbackText: l10n.hangUp,
    ),
    extra: {
      _CallExtra._roomId: ?roomId,
      _CallExtra._expiresAt: expiresAt.millisecondsSinceEpoch,
    },
    android: fci.AndroidParams(
      isCustomNotification: false,
      isShowLogo: false,
      // Bundled at res/raw/ringtone_default.ogg. Avoids the SecurityException
      // path that fires when the user has set a private file as their
      // system default ringtone (the package can't read it).
      ringtonePath: 'ringtone_default',
      backgroundColor: '#0a1931',
      incomingCallNotificationChannelName: l10n.callIncoming,
      missedCallNotificationChannelName: l10n.callMissed,
    ),
    ios: const fci.IOSParams(
      handleType: 'generic',
      supportsVideo: true,
      ringtonePath: 'system_ringtone_default',
    ),
  );
}

/// What we attach to a callkit call. It comes back with callkit's events and
/// in its list of calls, also after the process was killed.
class _CallExtra {
  _CallExtra.read(Object? extra)
    : roomId = extra is Map ? extra[_roomId] as String? : null,
      expiresAt = extra is Map && extra[_expiresAt] is int
          ? DateTime.fromMillisecondsSinceEpoch(extra[_expiresAt] as int)
          : null;

  static const _roomId = 'room_id';
  static const _expiresAt = 'expires_at';

  final String? roomId;
  final DateTime? expiresAt;
}
