import 'dart:async';
import 'dart:core';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:dio/dio.dart';
import 'package:flutter_callkit_incoming/entities/entities.dart' as fci;
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart' as callkit;
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' as webrtc_impl;
import 'package:matrix/matrix.dart';
import 'package:webrtc_interface/webrtc_interface.dart' hide Navigator;

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/dialer/dialer.dart';
import 'package:fluffychat/utils/platform_infos.dart';
import 'package:fluffychat/utils/ringer_vibration.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import '../../utils/voip/user_media_manager.dart';
import '../widgets/fluffy_chat_app.dart';
import '../widgets/matrix.dart';

// Wraps RTCPeerConnection to fix a DTLS role conflict that crashes iceRestart.
//
// When we answer as callee we commit to a=setup:active (DTLS client). On
// iceRestart our re-offer uses a=setup:actpass, but Firefox/Element responds
// a=setup:active (both want to be DTLS client). libwebrtc-android then throws
// "Failed to set SSL role for the transport" and the call is torn down before
// relay candidates get a chance to connect. We fix the conflict by rewriting
// the remote answer's a=setup:active → passive whenever we are already active.
class _DtlsRoleFixPeerConnection extends RTCPeerConnection {
  _DtlsRoleFixPeerConnection(this._pc) {
    _pc.onSignalingState = (s) => onSignalingState?.call(s);
    _pc.onConnectionState = (s) => onConnectionState?.call(s);
    _pc.onIceGatheringState = (s) => onIceGatheringState?.call(s);
    _pc.onIceConnectionState = (s) => onIceConnectionState?.call(s);
    _pc.onIceCandidate = (c) => onIceCandidate?.call(c);
    _pc.onAddStream = (s) => onAddStream?.call(s);
    _pc.onRemoveStream = (s) => onRemoveStream?.call(s);
    _pc.onAddTrack = (s, t) => onAddTrack?.call(s, t);
    _pc.onRemoveTrack = (s, t) => onRemoveTrack?.call(s, t);
    _pc.onDataChannel = (c) => onDataChannel?.call(c);
    _pc.onRenegotiationNeeded = () => onRenegotiationNeeded?.call();
    _pc.onTrack = (e) => onTrack?.call(e);
  }

  final RTCPeerConnection _pc;
  // Committed DTLS role (active/passive). Updated only when we see a final
  // role, not actpass, so re-offer actpass doesn't overwrite our real role.
  String? _localDtlsRole;

  @override
  RTCSignalingState? get signalingState => _pc.signalingState;
  @override
  RTCIceGatheringState? get iceGatheringState => _pc.iceGatheringState;
  @override
  RTCIceConnectionState? get iceConnectionState => _pc.iceConnectionState;
  @override
  RTCPeerConnectionState? get connectionState => _pc.connectionState;
  @override
  Map<String, dynamic> get getConfiguration => _pc.getConfiguration;

  @override
  Future<void> dispose() => _pc.dispose();
  @override
  Future<void> setConfiguration(Map<String, dynamic> configuration) =>
      _pc.setConfiguration(configuration);
  @override
  Future<RTCSessionDescription> createOffer([Map<String, dynamic> constraints = const {}]) =>
      _pc.createOffer(constraints);
  @override
  Future<RTCSessionDescription> createAnswer([Map<String, dynamic> constraints = const {}]) =>
      _pc.createAnswer(constraints);
  @override
  Future<void> addStream(MediaStream stream) => _pc.addStream(stream);
  @override
  Future<void> removeStream(MediaStream stream) => _pc.removeStream(stream);
  @override
  Future<RTCSessionDescription?> getLocalDescription() =>
      _pc.getLocalDescription();

  @override
  Future<void> setLocalDescription(RTCSessionDescription description) async {
    final match = RegExp(r'a=setup:(\w+)').firstMatch(description.sdp ?? '');
    if (match != null) {
      final role = match.group(1);
      if (role == 'active' || role == 'passive') {
        _localDtlsRole = role;
        Logs().d('[VOIP] DTLS local role: $_localDtlsRole (${description.type})');
      }
    }
    return _pc.setLocalDescription(description);
  }

  @override
  Future<RTCSessionDescription?> getRemoteDescription() =>
      _pc.getRemoteDescription();

  @override
  Future<void> setRemoteDescription(RTCSessionDescription description) {
    var sdp = description.sdp ?? '';
    if (description.type == 'answer' &&
        _localDtlsRole == 'active' &&
        sdp.contains('a=setup:active')) {
      Logs().i('[VOIP] Fixing DTLS role conflict: a=setup:active → passive in remote answer');
      sdp = sdp.replaceAll('a=setup:active', 'a=setup:passive');
    }
    return _pc.setRemoteDescription(RTCSessionDescription(sdp, description.type));
  }

  @override
  Future<void> addCandidate(RTCIceCandidate candidate) =>
      _pc.addCandidate(candidate);
  @override
  Future<List<StatsReport>> getStats([MediaStreamTrack? track]) =>
      _pc.getStats(track);
  @override
  List<MediaStream?> getLocalStreams() => _pc.getLocalStreams();
  @override
  List<MediaStream?> getRemoteStreams() => _pc.getRemoteStreams();
  @override
  Future<RTCDataChannel> createDataChannel(
    String label,
    RTCDataChannelInit dataChannelDict,
  ) => _pc.createDataChannel(label, dataChannelDict);
  @override
  Future<void> restartIce() => _pc.restartIce();
  @override
  Future<void> close() => _pc.close();
  @override
  RTCDTMFSender createDtmfSender(MediaStreamTrack track) =>
      _pc.createDtmfSender(track);
  @override
  Future<List<RTCRtpSender>> getSenders() => _pc.getSenders();
  @override
  Future<List<RTCRtpReceiver>> getReceivers() => _pc.getReceivers();
  @override
  Future<List<RTCRtpTransceiver>> getTransceivers() => _pc.getTransceivers();
  @override
  Future<RTCRtpSender> addTrack(MediaStreamTrack track, [MediaStream? stream]) {
    if (stream != null) return _pc.addTrack(track, stream);
    return _pc.addTrack(track);
  }

  @override
  Future<bool> removeTrack(RTCRtpSender sender) => _pc.removeTrack(sender);

  @override
  Future<RTCRtpTransceiver> addTransceiver({
    MediaStreamTrack? track,
    RTCRtpMediaType? kind,
    RTCRtpTransceiverInit? init,
  }) =>
      // The abstract class declares non-null params but the concrete flutter_webrtc
      // impl uses nullable. Cast through dynamic to match the actual runtime signature.
      (_pc as dynamic).addTransceiver(track: track, kind: kind, init: init)
          as Future<RTCRtpTransceiver>;
}

/// [VoIP] that doesn't wait for TURN servers before it creates a call. The SDK
/// asks for them without a time limit, so on a stalled connection nothing at
/// all would happen after "call", and it keeps the first answer for the life
/// of the process, long after the credentials in it expired.
/// [VoipPlugin.createPeerConnection] fetches them per call instead.
class _VoIP extends VoIP {
  _VoIP(super.client, super.delegate);

  @override
  Future<List<Map<String, dynamic>>> getIceServers() async => const [];
}

class VoipPlugin with WidgetsBindingObserver implements WebRTCDelegate {
  final MatrixState matrix;
  Client get client => matrix.client;

  String? _callkitAcceptedId;
  // Symmetric memo for decline: if the user declines from the lock screen
  // before the m.call.invite has been synced, there is no CallSession to
  // reject yet — remember the id so handleNewCall can reject it instead of
  // ringing in-app for a call the user already declined.
  String? _callkitDeclinedId;
  // Set on cold start when activeCalls() reports an accepted callkit entry.
  // The callkit entry's id does NOT match the Matrix call_id (callkit IDs
  // are minted by the push payload, Matrix IDs come from m.call.invite),
  // so we can't compare by id — we just remember "user has already accepted
  // a call via callkit" and auto-answer the first incoming ringing call.
  bool _callkitAcceptedOnColdStart = false;
  // Timestamp when cold-start flag was set. callkit's activeCalls() can
  // return STALE entries from a previous call that wasn't properly cleared
  // (e.g. app was force-killed before handleCallEnded ran). Without a
  // bound, the flag would auto-answer a brand-new call arriving hours
  // later. We only honor the flag for a brief window after plugin init.
  DateTime? _callkitAcceptedAt;
  static const _callkitAcceptedTtl = Duration(seconds: 15);
  StreamSubscription<fci.CallEvent?>? _callkitSubscription;
  Future<void>? _callkitRestoreFuture;

  VoipPlugin(this.matrix) {
    voip = _VoIP(client, this);
    if (!kIsWeb) {
      final wb = WidgetsBinding.instance;
      wb.addObserver(this);
      didChangeAppLifecycleState(wb.lifecycleState);
      if (PlatformInfos.isMobile) _initCallkit();
    }
  }

  void _initCallkit() {
    // Check if app was launched by the user accepting a call while it was killed.
    // EventChannel events are not buffered, so the actionCallAccept event fires
    // before our listener is registered. activeCalls() catches this case.
    // Track the future so handleNewCall can await it and avoid a cold-start
    // race where the m.call.invite arrives before _callkitAcceptedId is set.
    _callkitRestoreFuture = _restoreCallkitAcceptedId();

    _callkitSubscription?.cancel();
    _callkitSubscription = callkit.FlutterCallkitIncoming.onEvent.listen((fci.CallEvent? event) {
      switch (event?.event) {
        case fci.Event.actionCallAccept:
          Logs().i('[VOIP] callkit actionCallAccept id=${event?.body['id']}');
          unawaited(RingerVibration.stop());
          final callId = event?.body['id'] as String?;
          _callkitDeclinedId = null;
          // If handleNewCall already ran and the call is waiting, answer it now.
          if (callId != null) {
            final existing = voip.calls.entries
                .where((e) => e.key.callId == callId)
                .firstOrNull
                ?.value;
            if (existing != null) {
              Logs().i('[VOIP] callkit accept: existing call found, answering directly');
              // Answer first so the call transitions out of kRinging before
              // the overlay's initState reads the state — otherwise the dialer
              // briefly shows the answer/decline buttons again.
              unawaited(_answerFromCallkit(existing));
              if (overlayEntry == null) {
                addCallingOverlay(callId, existing);
              }
              return;
            }
          }
          Logs().i('[VOIP] callkit accept: storing id for auto-answer in handleNewCall');
          // Otherwise store the ID so handleNewCall can auto-answer when it fires.
          _callkitAcceptedId = callId;
          break;
        case fci.Event.actionCallDecline:
          unawaited(RingerVibration.stop());
          final callId = event?.body['id'] as String?;
          _callkitAcceptedId = null;
          if (callId != null) {
            final existing = voip.calls.entries
                .where((e) => e.key.callId == callId)
                .firstOrNull
                ?.value;
            if (existing != null) {
              existing.reject();
            } else {
              // Invite not synced yet — remember the decline so
              // handleNewCall rejects it instead of ringing in-app.
              Logs().i('[VOIP] callkit decline: no call yet, storing id for reject in handleNewCall');
              _callkitDeclinedId = callId;
            }
          }
          break;
        case fci.Event.actionCallTimeout:
        case fci.Event.actionCallEnded:
          unawaited(RingerVibration.stop());
          _callkitAcceptedId = null;
          _callkitDeclinedId = null;
          break;
        default:
          break;
      }
    });
  }

  bool background = false;
  bool speakerOn = false;
  late VoIP voip;
  OverlayEntry? overlayEntry;
  // callId the current overlayEntry was created for, so re-adding the overlay
  // for the same call is a no-op instead of a destructive remove+reinsert
  // (removing unmounts the old Calling widget, whose dispose() tears down the
  // very call the new overlay is about to show).
  String? _overlayCallId;
  // callId whose overlay stays up after the call ends (the dialer's post-call
  // decline summary); the dialer closes it through onClear.
  String? _heldOverlayCallId;
  BuildContext get context => matrix.context;

  /// Keeps the call screen of [callId] mounted when the call ends, until the
  /// dialer calls `onClear` or [releaseOverlayHold].
  void holdOverlayAfterEnd(String callId) => _heldOverlayCallId = callId;

  void releaseOverlayHold(String callId) {
    if (_heldOverlayCallId == callId) _heldOverlayCallId = null;
  }

  /// The com.trustwork.contact_request id stamped in [call]'s room, or null
  /// when this isn't a call-to-connect call.
  Future<int?> contactRequestIdForCall(CallSession call) =>
      _findContactRequestId(call.room);

  @override
  void didChangeAppLifecycleState(AppLifecycleState? state) {
    background =
        (state == AppLifecycleState.detached ||
        state == AppLifecycleState.paused);
  }

  Future<void> _restoreCallkitAcceptedId() async {
    try {
      final activeCalls = await callkit.FlutterCallkitIncoming.activeCalls();
      if (activeCalls is List) {
        for (final c in activeCalls) {
          if (c is Map) {
            final id = c['id'] as String?;
            // flutter_callkit_incoming v3 stores isAccepted:bool, not status:int.
            final isAccepted = c['isAccepted'] as bool? ?? false;
            if (id != null && isAccepted) {
              Logs().i('[VOIP] Cold-start: callkit reports accepted call (callkit id=$id) — will auto-answer first ringing Matrix call within ${_callkitAcceptedTtl.inSeconds}s');
              _callkitAcceptedOnColdStart = true;
              _callkitAcceptedAt = DateTime.now();
              break;
            }
          }
        }
      }
    } catch (e) {
      Logs().e('[VOIP] _restoreCallkitAcceptedId failed: $e');
    }

    // The initial background sync (run before VoIP is created) may have
    // already processed the m.call.invite event and advanced the sync token
    // past it. If so, the incremental sync will never re-deliver it and
    // handleNewCall would never fire. Replay the cached call events now so
    // VoIP can process any invite that was missed before it subscribed.
    if (_callkitAcceptedOnColdStart) {
      final pending = client.onCallEvents.value;
      if (pending != null && pending.isNotEmpty) {
        Logs().i('[VOIP] Replaying ${pending.length} cached call event(s) for auto-answer');
        client.onCallEvents.add(pending);
      } else {
        // No pending invite to auto-answer means the callkit entry is stale
        // (left over from a previously-killed call). Drop the flag and clear
        // callkit state so the next real call doesn't get auto-answered
        // without user consent.
        Logs().i('[VOIP] Cold-start flag set but no pending call events — treating as stale, clearing');
        _callkitAcceptedOnColdStart = false;
        _callkitAcceptedAt = null;
        try {
          await callkit.FlutterCallkitIncoming.endAllCalls();
        } catch (e) {
          Logs().w('[VOIP] endAllCalls failed: $e');
        }
      }
    }
  }

  // Scans the room's recent DB timeline for the com.trustwork.contact_request
  // card. A delivery room is not encrypted, but a direct chat that older
  // versions stamped for a call can be, and its events may still be stored as
  // m.room.encrypted if the key arrived after the sync that delivered them —
  // retry decryption before matching. Calling again from the Calls tab doesn't
  // post a new card, so look past the events of several unanswered calls.
  Future<int?> _findContactRequestId(Room room) async {
    final events = await client.database.getEventList(room, limit: 100);
    for (var event in events) {
      if (event.type == EventTypes.Encrypted) {
        try {
          event = await client.encryption
                  ?.decryptRoomEvent(event, store: true) ??
              event;
        } catch (e) {
          Logs().w('[CALL-CONNECT] decrypt during request scan failed: $e');
        }
        if (event.type == EventTypes.Encrypted) {
          Logs().w(
            '[CALL-CONNECT] undecryptable event ${event.eventId} in ${room.id} during request scan',
          );
          continue;
        }
      }
      if (event.type == 'com.trustwork.contact_request') {
        // My own request: they are calling me back, and only they can accept
        // it.
        if (event.senderId == client.userID) return null;
        final requestId = event.content.tryGet<int>('request_id');
        if (requestId == null) {
          Logs().w(
            '[CALL-CONNECT] contact_request event ${event.eventId} has no request_id',
          );
        }
        return requestId;
      }
    }
    Logs().i(
      '[CALL-CONNECT] no contact_request stamp in last 100 events of ${room.id} — not a call-to-connect call',
    );
    return null;
  }

  // Calls whose contact request we already accepted (or are accepting), so
  // overlapping answer paths (in-app button + callkit action) don't fire the
  // accept twice. Entries are dropped on failure so a later path can retry.
  final _contactAcceptedCallIds = <String>{};

  /// Callee side of call-to-connect: if [call]'s room carries a
  /// com.trustwork.contact_request stamp, accept the request via the
  /// Trustwork API so the room unlocks. Safe to call from every answer path —
  /// deduped per callId.
  Future<void> acceptContactRequestForCall(CallSession call) async {
    if (!_contactAcceptedCallIds.add(call.callId)) return;
    final requestId = await _findContactRequestId(call.room);
    if (requestId == null) return;
    final room = call.room;
    try {
      await TrustworkApiService.instance.acceptContactRequest(requestId);
      await matrix.contactsCache.refresh(matrix.store);
      unawaited(matrix.refreshIncomingRequestCount());
      // Not from the room's members: they may not be in memory yet.
      final callerId = call.remoteUserId;
      if (callerId != null) {
        unawaited(room.addToDirectChat(callerId));
      }
      unawaited(
        room
            .sendEvent({}, type: 'com.trustwork.contact_accepted')
            .catchError((_) => ''),
      );
    } on DioException catch (e) {
      _contactAcceptedCallIds.remove(call.callId);
      Logs().w('[CALL-CONNECT] acceptContactRequest($requestId) failed: '
          '${TrustworkApiService.friendlyError(e)}');
    } catch (e) {
      _contactAcceptedCallIds.remove(call.callId);
      Logs().w('[CALL-CONNECT] acceptContactRequest($requestId) failed: $e');
    }
  }

  void addCallingOverlay(String callId, CallSession call) {
    // The root navigator: the overlay of a tab or page navigator is hidden as
    // soon as another tab or page is shown.
    final navigator =
        FluffyChatApp.router.routerDelegate.navigatorKey.currentState;
    final overlay = navigator?.overlay;
    if (navigator == null || overlay == null) {
      // The app is still building its first frames (started by this call).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!call.callHasEnded) addCallingOverlay(callId, call);
      });
      return;
    }

    if (overlayEntry != null) {
      if (_overlayCallId == callId) {
        Logs().i(
          '[VOIP] addCallingOverlay: overlay for $callId already shown, skipping',
        );
        return;
      }
      Logs().e(
        '[VOIP] addCallingOverlay: replacing overlay for $_overlayCallId with $callId',
      );
      _removeOverlay();
    }
    // Overlay.of(context) is broken on web
    // falling back on a dialog
    if (kIsWeb) {
      showDialog(
        context: navigator.context,
        builder: (context) => Calling(
          client: client,
          callId: callId,
          call: call,
          onClear: () => Navigator.of(context).pop(),
        ),
      );
    } else {
      late final OverlayEntry entry;
      entry = OverlayEntry(
        builder: (_) => Calling(
          client: client,
          callId: callId,
          call: call,
          onClear: () => _removeOverlayEntry(entry),
        ),
      );
      overlayEntry = entry;
      _overlayCallId = callId;
      overlay.insert(entry);
    }
  }

  void _removeOverlay() {
    final entry = overlayEntry;
    overlayEntry = null;
    _overlayCallId = null;
    _heldOverlayCallId = null;
    entry?.remove();
  }

  // Entry-specific removal: a stale onClear (e.g. the previous call's delayed
  // clear timer in the dialer) must not remove the overlay of a newer call.
  void _removeOverlayEntry(OverlayEntry entry) {
    if (!identical(entry, overlayEntry)) return;
    _removeOverlay();
  }

  @override
  MediaDevices get mediaDevices => webrtc_impl.navigator.mediaDevices;

  @override
  bool get isWeb => kIsWeb;

  static const _turnServerTimeout = Duration(seconds: 3);
  List<Map<String, dynamic>>? _lastIceServers;

  @override
  Future<RTCPeerConnection> createPeerConnection(
    Map<String, dynamic> configuration, [
    Map<String, dynamic> constraints = const {},
  ]) async {
    // TURN credentials are short-lived, so fetch them for every call. Without
    // an answer in time, the last known ones are still the best guess.
    var servers = configuration['iceServers'];
    try {
      final turn = await client.getTurnServer().timeout(_turnServerTimeout);
      servers = _lastIceServers = <Map<String, dynamic>>[
        {
          'urls': turn.uris,
          'username': turn.username,
          'credential': turn.password,
        },
      ];
    } catch (e, s) {
      Logs().w('[VOIP] getTurnServer failed', e, s);
      servers = _lastIceServers ?? servers;
    }

    // Sanitize URLs: matrix homeservers commonly emit
    //   turns:host?transport=udp
    // which is invalid (TURNS = TLS over TCP). Chrome's libwebrtc tolerates
    // it; libwebrtc on Android (via flutter_webrtc) sometimes rejects the
    // whole entry, which leaves us with no relay candidates — calls work
    // only on the same LAN. Filter the bogus combos out.
    if (servers is List) {
      final cleaned = <Map<String, dynamic>>[];
      for (final s in servers) {
        if (s is! Map) continue;
        final urlsRaw = s['urls'];
        List<String> urls;
        if (urlsRaw is List) {
          urls = urlsRaw.whereType<String>().toList();
        } else if (urlsRaw is String) {
          urls = [urlsRaw];
        } else {
          urls = const [];
        }
        final filtered = urls.where((u) {
          // drop turns:...?transport=udp — invalid per RFC 7065 (TURNS is TCP).
          if (u.startsWith('turns:') && u.contains('transport=udp')) {
            return false;
          }
          return true;
        }).toList();
        if (filtered.isEmpty) continue;
        cleaned.add(<String, dynamic>{
          ...Map<String, dynamic>.from(s),
          'urls': filtered,
        });
      }
      Logs().i('[VOIP] createPeerConnection iceServers (sanitized): $cleaned');
      configuration = {...configuration, 'iceServers': cleaned};
    }
    final pc = await webrtc_impl.createPeerConnection(configuration, constraints);
    return _DtlsRoleFixPeerConnection(pc);
  }

  @override
  Future<void> playRingtone() async {
    if (!background) {
      try {
        await UserMediaManager().startRingingTone();
      } catch (_) {}
    }
  }

  /// Whether an incoming call is waiting to be answered.
  bool get _incomingCallRings {
    final call = voip.currentCID == null ? null : voip.calls[voip.currentCID];
    return call != null &&
        !call.isOutgoing &&
        _isWaiting(call) &&
        !isAnswering(call.callId);
  }

  static bool _isWaiting(CallSession call) =>
      call.state == CallState.kFledgling || call.isRinging;

  // Also in background: the tone started while the app was open and loops
  // until it is stopped.
  //
  // The SDK doesn't say which call this is for. Turning a second caller away
  // as busy ends up here too, and must not silence the call that still rings;
  // that one stops its tone itself, see [registerListeners].
  @override
  Future<void> stopRingtone() async {
    if (_incomingCallRings) return;
    try {
      await UserMediaManager().stopRingingTone();
    } catch (_) {}
  }

  @override
  Future<void> handleNewCall(CallSession call) async {
    Logs().i('[VOIP] handleNewCall enter id=${call.callId} state=${call.state} acceptedId=$_callkitAcceptedId coldStartAccepted=$_callkitAcceptedOnColdStart restorePending=${_callkitRestoreFuture != null}');
    // On cold start the m.call.invite can be processed before activeCalls()
    // sets the cold-start flag. Wait for the restore so we don't fall
    // through to the ringing-overlay path for a call the user already
    // accepted.
    if (_callkitRestoreFuture != null) {
      try {
        await _callkitRestoreFuture;
      } catch (_) {}
    }
    Logs().i('[VOIP] handleNewCall after-restore id=${call.callId} acceptedId=$_callkitAcceptedId coldStartAccepted=$_callkitAcceptedOnColdStart');

    // The SDK finishes setting a call up (microphone, kRinging) even when it
    // ended in the meantime, e.g. the caller gave up while the microphone
    // dialog was open. Nothing would ever end such a call again.
    if (!voip.calls.containsValue(call)) {
      Logs().i('[VOIP] handleNewCall: ${call.callId} is already over');
      _answeredCallIds.remove(call.callId);
      await call.terminate(CallParty.kLocal, CallErrorCode.userHangup, false);
      // terminate() leaves the microphone open while another call is current.
      await call.cleanUp();
      return;
    }

    // The user already declined this call from the lock screen before the
    // invite was synced — reject it instead of ringing in-app. (Cold-start
    // declines have no id to match, mirroring the accept limitation; callkit
    // itself dismisses the lock-screen UI in that case.)
    if (_callkitDeclinedId == call.callId) {
      Logs().i('[VOIP] handleNewCall: call ${call.callId} was declined via callkit, rejecting');
      _callkitDeclinedId = null;
      try {
        await call.reject();
      } catch (e) {
        Logs().w('[VOIP] reject after callkit decline failed: $e');
      }
      unawaited(callkit.FlutterCallkitIncoming.endCall(call.callId));
      return;
    }

    // Cold-start auto-answer: if callkit reported an accepted call when we
    // booted, the very first ringing Matrix call we see is the one the user
    // accepted. The callkit id and Matrix call_id don't match, so we can't
    // compare them — we just consume the flag here.
    // Time-bound the flag: callkit's activeCalls() can return stale entries
    // from previously killed calls. Without a TTL a brand-new call arriving
    // hours later would be auto-answered against the user's consent.
    final acceptedAt = _callkitAcceptedAt;
    final flagFresh = acceptedAt != null &&
        DateTime.now().difference(acceptedAt) < _callkitAcceptedTtl;
    if (_callkitAcceptedOnColdStart && !flagFresh) {
      Logs().i('[VOIP] Discarding stale cold-start accept flag (age=${acceptedAt == null ? 'null' : DateTime.now().difference(acceptedAt).inSeconds}s)');
      _callkitAcceptedOnColdStart = false;
      _callkitAcceptedAt = null;
    }
    final coldStartMatch = _callkitAcceptedOnColdStart &&
        flagFresh &&
        call.isRinging &&
        !call.isOutgoing;
    if (coldStartMatch) {
      _callkitAcceptedOnColdStart = false;
      _callkitAcceptedAt = null;
    }

    // If the user already accepted from the callkit lock-screen UI, auto-answer.
    // The foreground service can be started here because the user has just
    // interacted with the callkit notification — Android treats that as an
    // eligible state for starting a microphone-type FGS.
    if (_callkitAcceptedId == call.callId || coldStartMatch) {
      Logs().i('[VOIP] handleNewCall: AUTO-ANSWER path id=${call.callId} (coldStart=$coldStartMatch)');
      _callkitAcceptedId = null;
      // Answer before showing the overlay so the dialer doesn't briefly
      // render the ringing UI (answer/decline buttons) on top of a call
      // the user already accepted from the lock-screen callkit notification.
      await _answerFromCallkit(call);
      Logs().i('[VOIP] handleNewCall: answered, state=${call.state}, adding overlay');
      addCallingOverlay(call.callId, call);
      return;
    }
    Logs().i('[VOIP] handleNewCall: RINGING path (no auto-answer) id=${call.callId}');

    // Show the call screen immediately — don't wait for foreground service
    // setup. A no-op for an incoming call that [registerListeners] already
    // shows, or that the callkit accept handler answered while we awaited the
    // restore future above.
    addCallingOverlay(call.callId, call);
    if (call.isOutgoing) {
      // Keeps the microphone and the process alive when the caller leaves the
      // app or locks the phone. Allowed here: the user just placed the call
      // from the open app and the microphone is already in use.
      if (PlatformInfos.isAndroid) {
        unawaited(_startForegroundService(call, bringToFront: false));
      }
      return;
    }
    // We deliberately do NOT start the foreground service here: on Android 14+
    // (targetSDK 34+) starting a microphone-type FGS while the call is still
    // ringing throws SecurityException and triggers a 5-second restart loop.
    // The service is started by the dialer when the user actually answers.
    if (call.isRinging && !isAnswering(call.callId)) {
      unawaited(RingerVibration.start());
    }
  }

  // Calls we already invoked answer() on. The SDK's own reentrancy guard
  // (_inviteOrAnswerSent) is only set after createAnswer + the network send
  // complete, so two overlapping answer() calls (in-app answer button +
  // callkit notification action) would both run createAnswer on the same
  // peer connection.
  final _answeredCallIds = <String>{};

  /// Whether the user accepted this call, though it may still be [CallState]
  /// ringing until the answer is under way.
  bool isAnswering(String callId) => _answeredCallIds.contains(callId);

  /// Single funnel for answering a call — all answer paths (callkit accept,
  /// cold-start auto-answer, dialer answer button) must go through here so
  /// [CallSession.answer] runs at most once per call.
  Future<void> answerCall(CallSession call) async {
    if (!_answeredCallIds.add(call.callId)) {
      Logs().i(
        '[VOIP] answerCall: ${call.callId} already being answered, ignoring',
      );
      return;
    }
    unawaited(stopRingtone());
    // Accepted through callkit: the call screen may already be up and ringing.
    if (_overlayCallId == call.callId) overlayEntry?.markNeedsBuild();
    // answer() needs the microphone, which the SDK opens before kRinging.
    if (call.state == CallState.kFledgling) {
      await call.onCallStateChanged.stream.firstWhere(
        (state) => state != CallState.kFledgling,
      );
      if (!call.isRinging) return;
    }
    await call.answer();
  }

  /// Shared accept path for callkit-driven answers (warm accept on an
  /// existing call and the handleNewCall auto-answer): starts the microphone
  /// foreground service, accepts a pending contact request in the call's
  /// room, and answers through the reentrancy funnel. The FGS can be started
  /// here because the user just interacted with the callkit notification,
  /// which Android treats as an eligible state for a microphone-type FGS.
  Future<void> _answerFromCallkit(CallSession call) async {
    if (PlatformInfos.isAndroid) {
      unawaited(_startForegroundService(call));
    }
    // If this call arrived in a contact-request delivery room, accept the
    // request so the room unlocks. Fire-and-forget alongside the call answer.
    unawaited(acceptContactRequestForCall(call));
    await answerCall(call);
  }

  /// Called by the dialer when the user answers a call from the in-app overlay.
  /// Starts the microphone-type foreground service so mic capture survives
  /// the app going to background after accept.
  Future<void> onCallAnswered(CallSession call) async {
    if (PlatformInfos.isAndroid) {
      // The same call may be ringing in callkit when the user opened the app
      // by its icon. Not endCall: for a call that wasn't accepted in callkit
      // it fires the decline event, and our listener would reject the call.
      unawaited(
        callkit.FlutterCallkitIncoming.hideCallkitIncoming(
          fci.CallKitParams(id: call.callId),
        ),
      );
      unawaited(_startForegroundService(call));
    }
  }

  // The call that was answered from outside the app, which opened it. When it
  // ends, the user goes back to where they were.
  String? _openedAppForCallId;

  Future<void> _startForegroundService(
    CallSession call, {
    bool bringToFront = true,
  }) async {
    try {
      // When the app is already in the foreground, don't relaunch the
      // activity or wake up the screen — those calls trigger an Activity
      // re-create on some OEMs (observed on OnePlus/ColorOS), which tears
      // down the Calling overlay mid-connection. The overlay's dispose()
      // then calls call.cleanUp(), terminating the call we just answered.
      // Only set lock-screen visibility / launch-app when the user
      // actually needs the app brought to front.
      if (bringToFront && !await FlutterForegroundTask.isAppOnForeground) {
        _openedAppForCallId = call.callId;
        FlutterForegroundTask.setOnLockScreenVisibility(true);
        FlutterForegroundTask.wakeUpScreen();
        FlutterForegroundTask.launchApp();
      }
      if (call.callHasEnded) return;
      await FlutterForegroundTask.startService(
        serviceTypes: [ForegroundServiceTypes.microphone],
        notificationTitle: 'Call in progress',
        notificationText: 'Trustwork call active',
      );
      // Ended while the service was starting: handleCallEnded had nothing to
      // stop yet.
      if (call.callHasEnded && voip.currentCID == null) {
        await FlutterForegroundTask.stopService();
      }
    } catch (e) {
      Logs().e('VOIP foreground failed $e');
    }
  }

  @override
  Future<void> handleCallEnded(CallSession session) async {
    _answeredCallIds.remove(session.callId);
    _contactAcceptedCallIds.remove(session.callId);
    if (_overlayCallId == session.callId &&
        _heldOverlayCallId != session.callId) {
      _removeOverlay();
    }
    if (PlatformInfos.isAndroid) {
      FlutterForegroundTask.setOnLockScreenVisibility(false);
      FlutterForegroundTask.stopService();
      if (_openedAppForCallId == session.callId) {
        FlutterForegroundTask.minimizeApp();
      }
      _openedAppForCallId = null;
    }
    if (PlatformInfos.isMobile) {
      unawaited(RingerVibration.stop());
      await callkit.FlutterCallkitIncoming.endCall(session.callId);
    }
    if (!session.isOutgoing &&
        session.hangupReason == CallErrorCode.userMediaFailed) {
      // The SDK gives up silently and the caller would go on ringing.
      _sendReject(session, CallErrorCode.userMediaFailed);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(L10n.of(context).callNeedsMicrophone)),
      );
    }
  }

  /// `m.call.reject` with a [reason], which the SDK can read but not send.
  void _sendReject(CallSession call, CallErrorCode reason) => unawaited(
    call.room
        .sendEvent({
          'call_id': call.callId,
          'party_id': call.localPartyId,
          'version': voipProtoVersion,
          'reason': reason.reason,
        }, type: EventTypes.CallReject)
        .then(
          (_) {},
          onError: (Object e, StackTrace s) =>
              Logs().w('[VOIP] sending reject failed', e, s),
        ),
  );

  @override
  Future<void> handleGroupCallEnded(GroupCallSession groupCall) async {
    // TODO: implement handleGroupCallEnded
  }

  @override
  Future<void> handleNewGroupCall(GroupCallSession groupCall) async {
    // TODO: implement handleNewGroupCall
  }

  @override
  // TODO: implement canHandleNewCall
  bool get canHandleNewCall =>
      voip.currentCID == null && voip.currentGroupCID == null;

  @override
  Future<void> handleMissedCall(CallSession session) async {
    // Turned away because we are in another call: the SDK never removes such
    // a call, nor does it tell the caller. Nothing here may touch the other
    // call, which may itself still be ringing.
    if (voip.currentCID != null && voip.calls.containsValue(session)) {
      voip.calls.removeWhere((_, call) => identical(call, session));
      _sendReject(session, CallErrorCode.userBusy);
      if (PlatformInfos.isMobile) {
        // Does nothing unless a push made callkit ring for this call as well.
        await callkit.FlutterCallkitIncoming.endCall(session.callId);
      }
      return;
    }
    _answeredCallIds.remove(session.callId);
    _contactAcceptedCallIds.remove(session.callId);
    if (PlatformInfos.isMobile) {
      unawaited(RingerVibration.stop());
      await callkit.FlutterCallkitIncoming.endCall(session.callId);
    }
  }

  @override
  EncryptionKeyProvider? get keyProvider => null;

  @override
  Future<void> registerListeners(CallSession session) async {
    // The microphone was granted after the call had ended.
    session.onStreamAdd.stream.listen((_) {
      if (session.callHasEnded) unawaited(session.cleanUp());
    });
    if (session.isOutgoing) return;
    session.onCallStateChanged.stream.listen((_) {
      if (!_isWaiting(session)) unawaited(stopRingtone());
    });
    unawaited(_showIncomingCall(session));
  }

  /// Shows an incoming call before the SDK opens the microphone for it: the
  /// user may first have to answer the permission dialog, and has to see what
  /// rings. [handleNewCall] only comes after that.
  Future<void> _showIncomingCall(CallSession call) async {
    // The dialog used on web can't be added twice; handleNewCall opens it.
    if (kIsWeb) return;
    try {
      await _callkitRestoreFuture;
    } catch (_) {}
    if (!_isWaiting(call) ||
        isAnswering(call.callId) ||
        _settledInCallkit(call.callId)) {
      return;
    }
    addCallingOverlay(call.callId, call);
  }

  /// Whether the user already accepted or declined this call in callkit, so
  /// [handleNewCall] answers or rejects it and the call must not ring in-app.
  bool _settledInCallkit(String callId) =>
      _callkitAcceptedId == callId ||
      _callkitDeclinedId == callId ||
      _callkitAcceptedOnColdStart;

  void dispose() {
    _callkitSubscription?.cancel();
    WidgetsBinding.instance.removeObserver(this);
  }
}
