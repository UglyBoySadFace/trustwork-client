import 'dart:async';
import 'dart:core';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:dio/dio.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' as webrtc_impl;
import 'package:matrix/matrix.dart';
import 'package:webrtc_interface/webrtc_interface.dart' hide Navigator;

import 'package:fluffychat/pages/chat_list/chat_list.dart';
import 'package:fluffychat/pages/dialer/dialer.dart';
import 'package:fluffychat/utils/platform_infos.dart';
import 'package:fluffychat/utils/ringer_vibration.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/utils/voip/background_call_service.dart';
import 'package:fluffychat/utils/voip/call_event_buffer.dart';
import '../../utils/voip/user_media_manager.dart';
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

class VoipPlugin
    with WidgetsBindingObserver
    implements WebRTCDelegate, InAppCalls {
  final MatrixState matrix;
  Client get client => matrix.client;

  late final CallEventBuffer _callEvents;
  bool _disposed = false;

  VoipPlugin(this.matrix) {
    // Before VoIP: it has to see each batch of call events first.
    _callEvents = CallEventBuffer.of(client);
    voip = VoIP(client, this);
    _callEvents.connect(hasCall);
    if (!kIsWeb) {
      final wb = WidgetsBinding.instance;
      wb.addObserver(this);
      didChangeAppLifecycleState(wb.lifecycleState);
    }
    BackgroundCallService.instance.attach(client, this);
    unawaited(_replayMissedEvents());
  }

  /// Hands the calls to VoIP that arrived before it existed: the app was
  /// started by a push, or the first sync was faster than the GUI.
  Future<void> _replayMissedEvents() async {
    await BackgroundCallService.instance.ready;
    if (!_disposed) _callEvents.replay();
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
    if (state == AppLifecycleState.resumed) unawaited(_takeOverRinging());
  }

  /// Callkit rang for a call that came in the background. Once the user opens
  /// the app, our screen rings instead, so that answering there ends it all.
  Future<void> _takeOverRinging() async {
    final call = voip.calls[voip.currentCID];
    if (call == null || call.isOutgoing || !call.isRinging) return;
    if (!BackgroundCallService.instance.silenceCallkit(call.callId)) return;
    try {
      // In case it still plays from before the app was left.
      await UserMediaManager().stopRingingTone();
    } catch (_) {}
    if (call.isRinging) await playRingtone();
  }

  /// What the user decided for [callId] on the system incoming-call UI. Usable
  /// from [registerListeners] on.
  Future<CallkitDecision> callkitDecisionFor(String callId) =>
      BackgroundCallService.instance.decisionFor(callId);

  CallSession? _sessionFor(String callId) => voip.calls.entries
      .where((e) => e.key.callId == callId)
      .firstOrNull
      ?.value;

  @override
  String? get currentCallId => voip.currentCID?.callId;

  @override
  bool hasCall(String callId) => _sessionFor(callId) != null;

  @override
  bool shouldRingOutside(String callId) {
    final current = currentCallId;
    if (current != null && current != callId) return false;
    final state = _sessionFor(callId)?.state;
    if (state == CallState.kCreateAnswer ||
        state == CallState.kConnecting ||
        state == CallState.kConnected) {
      return false;
    }
    // The app is visible, e.g. under the notification shade, and rings itself.
    return background || _overlayCallId != callId;
  }

  @override
  void onCallkitAccept(String callId) {
    final call = _sessionFor(callId);
    // Before it rings, a call has no media to answer with. handleNewCall
    // answers it then.
    if (call == null || call.isOutgoing || !call.isRinging) return;
    Logs().i('[VOIP] callkit accept: answering $callId');
    // Answer first so the call transitions out of kRinging before
    // the overlay's initState reads the state — otherwise the dialer
    // briefly shows the answer/decline buttons again.
    unawaited(_answerFromCallkit(call));
    if (overlayEntry == null) addCallingOverlay(callId, call);
  }

  @override
  void onCallkitDecline(String callId) =>
      unawaited(_sessionFor(callId)?.reject());

  @override
  void onCallkitHangup(String callId) {
    final call = _sessionFor(callId);
    if (call == null || call.callHasEnded) return;
    unawaited(call.hangup(reason: CallErrorCode.userHangup));
  }

  // Scans the room's recent DB timeline for the com.trustwork.contact_request
  // stamp. The DM room is E2EE when the callee owns device keys, so events
  // may still be stored as m.room.encrypted if the key arrived after the
  // sync that delivered them — retry decryption before matching.
  Future<int?> _findContactRequestId(Room room) async {
    final events = await client.database.getEventList(room, limit: 30);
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
      '[CALL-CONNECT] no contact_request stamp in last 30 events of ${room.id} — not a call-to-connect call',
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
      final callerId = room
          .getParticipants()
          .where((m) => m.id != client.userID)
          .firstOrNull
          ?.id;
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
    final context = ChatList.contextForVoip ?? this.context;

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
        context: context,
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
      Overlay.of(context).insert(entry);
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

  @override
  Future<RTCPeerConnection> createPeerConnection(
    Map<String, dynamic> configuration, [
    Map<String, dynamic> constraints = const {},
  ]) async {
    Logs().i('[VOIP] createPeerConnection iceServers (raw): ${configuration['iceServers']}');
    // If the SDK didn't supply any TURN/STUN servers, fetch them ourselves
    // from the homeserver so calls between different networks can traverse NAT.
    final rawServers = configuration['iceServers'];
    var servers = rawServers;
    if (rawServers == null || (rawServers is List && rawServers.isEmpty)) {
      try {
        final turn = await client.getTurnServer();
        servers = <Map<String, dynamic>>[
          {
            'urls': turn.uris,
            if (turn.username != null) 'username': turn.username,
            if (turn.password != null) 'credential': turn.password,
          },
        ];
        Logs().i('[VOIP] Injecting fallback iceServers from /voip/turnServer: $servers');
      } catch (e, s) {
        Logs().w('[VOIP] getTurnServer failed', e, s);
      }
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

  @override
  Future<void> stopRingtone() async {
    if (!background) {
      try {
        await UserMediaManager().stopRingingTone();
      } catch (_) {}
    }
  }

  @override
  Future<void> handleNewCall(CallSession call) async {
    if (!call.isOutgoing) {
      final decision = await callkitDecisionFor(call.callId);
      Logs().i('[VOIP] handleNewCall id=${call.callId} state=${call.state} callkit=${decision.name}');

      // While the SDK was creating the call, it dropped what came in for it.
      final redelivered = _callEvents.redeliver(call.callId);

      // The caller may have hung up by then, or the user declined on the lock
      // screen. The SDK ends the call itself if it gets to see a hangup now.
      if (_callEvents.isOver(call.callId)) {
        if (!redelivered) {
          await call.terminate(
            CallParty.kLocal,
            CallErrorCode.userHangup,
            true,
          );
        }
        return;
      }

      // If the user already accepted this very call on the system UI,
      // auto-answer. The foreground service can be started here because the
      // user has just interacted with the callkit notification — Android
      // treats that as an eligible state for starting a microphone-type FGS.
      if (decision == CallkitDecision.accepted && call.isRinging) {
        Logs().i('[VOIP] handleNewCall: AUTO-ANSWER path id=${call.callId}');
        // Answer before showing the overlay so the dialer doesn't briefly
        // render the ringing UI (answer/decline buttons) on top of a call
        // the user already accepted from the lock-screen callkit notification.
        try {
          await _answerFromCallkit(call);
        } catch (e, s) {
          // Show the call anyway; it must be possible to hang up.
          Logs().e('[VOIP] answering ${call.callId} failed', e, s);
        }
        if (!call.callHasEnded) addCallingOverlay(call.callId, call);
        return;
      }

      // The app is visible and rings itself, so callkit must not ring as well.
      if (!background) {
        BackgroundCallService.instance.silenceCallkit(call.callId);
      }
    }
    Logs().i('[VOIP] handleNewCall: RINGING path (no auto-answer) id=${call.callId}');

    // The callkit accept handler may have answered this call and added its
    // overlay while we were awaiting its decision above — in that case
    // re-adding the overlay or starting the ringer would fight the live call.
    if (overlayEntry != null && _overlayCallId == call.callId) {
      Logs().i(
        '[VOIP] handleNewCall: overlay for ${call.callId} already shown, skipping ringing path',
      );
      return;
    }

    // Show the call screen immediately — don't wait for foreground service setup.
    // We deliberately do NOT start the foreground service here: on Android 14+
    // (targetSDK 34+) starting a microphone-type FGS while the call is still
    // ringing throws SecurityException and triggers a 5-second restart loop.
    // The service is started by the dialer when the user actually answers.
    addCallingOverlay(call.callId, call);
    if (call.isRinging && !call.isOutgoing) {
      unawaited(RingerVibration.start());
    }
  }

  // Calls we already invoked answer() on. The SDK's own reentrancy guard
  // (_inviteOrAnswerSent) is only set after createAnswer + the network send
  // complete, so two overlapping answer() calls (in-app answer button +
  // callkit notification action) would both run createAnswer on the same
  // peer connection.
  final _answeredCallIds = <String>{};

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
      unawaited(_startForegroundService());
    }
    // If this call arrived in a contact-request delivery room, accept the
    // request so the room unlocks. Fire-and-forget alongside the call answer.
    unawaited(acceptContactRequestForCall(call));
    await answerCall(call);
  }

  /// Called by the dialer when the user answers a call from the in-app overlay.
  /// Starts the microphone-type foreground service so mic capture survives
  /// the app going to background after accept.
  Future<void> onCallAnswered() async {
    if (PlatformInfos.isAndroid) {
      unawaited(_startForegroundService());
    }
  }

  Future<void> _startForegroundService() async {
    try {
      final wasForeground = await FlutterForegroundTask.isAppOnForeground;
      // When the app is already in the foreground, don't relaunch the
      // activity or wake up the screen — those calls trigger an Activity
      // re-create on some OEMs (observed on OnePlus/ColorOS), which tears
      // down the Calling overlay mid-connection. The overlay's dispose()
      // then calls call.cleanUp(), terminating the call we just answered.
      // Only set lock-screen visibility / launch-app when the user
      // actually needs the app brought to front.
      if (wasForeground != true) {
        FlutterForegroundTask.setOnLockScreenVisibility(true);
        FlutterForegroundTask.wakeUpScreen();
        FlutterForegroundTask.launchApp();
      }
      await matrix.store.setString(
        'wasForeground',
        wasForeground == true ? 'true' : 'false',
      );
      final l10n = await loadCallL10n();
      await FlutterForegroundTask.startService(
        serviceTypes: [ForegroundServiceTypes.microphone],
        notificationTitle: l10n.callInProgress,
        notificationText: l10n.callActiveInTrustwork,
      );
    } catch (e) {
      Logs().e('VOIP foreground failed $e');
    }
  }

  @override
  Future<void> handleCallEnded(CallSession session) async {
    _onCallOver(session);
    _answeredCallIds.remove(session.callId);
    _contactAcceptedCallIds.remove(session.callId);
    if (PlatformInfos.isMobile) {
      unawaited(RingerVibration.stop());
      await BackgroundCallService.instance.endCallkit(session.callId);
    }
    if (overlayEntry != null) {
      if (_heldOverlayCallId != session.callId) _removeOverlay();
      if (PlatformInfos.isAndroid) {
        FlutterForegroundTask.setOnLockScreenVisibility(false);
        FlutterForegroundTask.stopService();
        final wasForeground = matrix.store.getString('wasForeground');
        if (wasForeground == 'false') FlutterForegroundTask.minimizeApp();
      }
    }
  }

  @override
  Future<void> handleGroupCallEnded(GroupCallSession groupCall) async {
    // TODO: implement handleGroupCallEnded
  }

  @override
  Future<void> handleNewGroupCall(GroupCallSession groupCall) async {
    // TODO: implement handleNewGroupCall
  }

  /// [session] neither rings nor runs any more. Before anything else is done
  /// about it: callkit's events for a call that is over are ignored, and in
  /// the background the sync loop may stop.
  void _onCallOver(CallSession session, {bool missed = false}) {
    _callEvents.markOver(session.callId);
    final backgroundCalls = BackgroundCallService.instance;
    backgroundCalls.onSessionOver(session.callId);
    if (session.isOutgoing || session.answeredByUs) return;
    // Our own timer ended the ringing, or the caller did. A call turned away
    // because of another one (busy) is none of these.
    final timedOut = session.hangupReason == CallErrorCode.inviteTimeout;
    if (!timedOut && (!missed || currentCallId != null)) return;
    unawaited(
      backgroundCalls.showMissedCall(
        session.callId,
        callerName: matrix.contactsCache.label(session.remoteUserId ?? ''),
        isVideo: session.type == CallType.kVideo,
      ),
    );
  }

  @override
  // TODO: implement canHandleNewCall
  bool get canHandleNewCall =>
      !_disposed && voip.currentCID == null && voip.currentGroupCID == null;

  @override
  Future<void> handleMissedCall(CallSession session) async {
    if (_disposed) return;
    _onCallOver(session, missed: true);
    _answeredCallIds.remove(session.callId);
    _contactAcceptedCallIds.remove(session.callId);
    if (PlatformInfos.isMobile) {
      unawaited(RingerVibration.stop());
      await BackgroundCallService.instance.endCallkit(session.callId);
    }
  }

  @override
  EncryptionKeyProvider? get keyProvider => null;

  @override
  Future<void> registerListeners(CallSession session) async {}

  /// [voip] never cancels its client subscriptions, so it keeps getting call
  /// events. After this it turns every call down without telling anybody.
  void dispose() {
    _disposed = true;
    _callEvents.disconnect();
    BackgroundCallService.instance.detach(this);
    WidgetsBinding.instance.removeObserver(this);
  }
}
