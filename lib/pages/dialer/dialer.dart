/*
 *   Famedly
 *   Copyright (C) 2019, 2020, 2021 Famedly GmbH
 *
 *   This program is free software: you can redistribute it and/or modify
 *   it under the terms of the GNU Affero General Public License as
 *   published by the Free Software Foundation, either version 3 of the
 *   License, or (at your option) any later version.
 *
 *   This program is distributed in the hope that it will be useful,
 *   but WITHOUT ANY WARRANTY; without even the implied warranty of
 *   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
 *   GNU Affero General Public License for more details.
 *
 *   You should have received a copy of the GNU Affero General Public License
 *   along with this program.  If not, see <https://www.gnu.org/licenses/>.
 */

import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:api_client/api_client.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' hide VideoRenderer;
import 'package:just_audio/just_audio.dart';
import 'package:matrix/matrix.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/data_sharing/data_sharing_approval_card.dart';
import 'package:fluffychat/pages/dialer/call_stats_overlay.dart';
import 'package:fluffychat/pages/dialer/data_sharing_request_sheet.dart';
import 'package:fluffychat/pages/dialer/decline_with_message_sheet.dart';
import 'package:fluffychat/pages/dialer/view_model/call_consent_view_model.dart';
import 'package:fluffychat/pages/dialer/view_model/caller_identity_view_model.dart';
import 'package:fluffychat/pages/dialer/view_model/info_request_view_model.dart';
import 'package:fluffychat/pages/dialer/view_model/post_call_summary_view_model.dart';
import 'package:fluffychat/pages/dialer/widgets/call_controls.dart';
import 'package:fluffychat/pages/dialer/widgets/call_screen_layout.dart';
import 'package:fluffychat/pages/dialer/widgets/caller_header.dart';
import 'package:fluffychat/pages/dialer/widgets/caller_shares_card.dart';
import 'package:fluffychat/pages/dialer/widgets/incoming_call_view.dart';
import 'package:fluffychat/pages/dialer/widgets/post_call_summary.dart';
import 'package:fluffychat/utils/contact_rooms.dart';
import 'package:fluffychat/utils/data_sharing/data_sharing_service.dart';
import 'package:fluffychat/utils/data_sharing/individual_sharing_store.dart';
import 'package:fluffychat/utils/data_sharing/shareable_field.dart';
import 'package:fluffychat/utils/data_sharing/sharing_preferences_cache.dart';
import 'package:fluffychat/utils/platform_infos.dart';
import 'package:fluffychat/utils/ringer_vibration.dart';
import 'package:fluffychat/utils/voip/user_media_manager.dart';
import 'package:fluffychat/utils/voip/video_renderer.dart';
import 'package:fluffychat/utils/voip_plugin.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/layouts/trustwork_background.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/trustwork/call_button.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'pip/pip_view.dart';

class _StreamView extends StatelessWidget {
  const _StreamView(
    this.wrappedStream, {
    this.mainView = false,
    required this.matrixClient,
  });

  final WrappedMediaStream wrappedStream;
  final Client matrixClient;

  final bool mainView;

  Uri? get avatarUrl => wrappedStream.getUser().avatarUrl;

  String? get displayName => wrappedStream.displayName;

  String get avatarName => wrappedStream.avatarName;

  bool get isLocal => wrappedStream.isLocal();

  bool get mirrored =>
      wrappedStream.isLocal() &&
      wrappedStream.purpose == SDPStreamMetadataPurpose.Usermedia;

  bool get audioMuted => wrappedStream.audioMuted;

  bool get videoMuted => wrappedStream.videoMuted;

  bool get isScreenSharing =>
      wrappedStream.purpose == SDPStreamMetadataPurpose.Screenshare;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(color: Colors.black54),
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          VideoRenderer(
            wrappedStream,
            mirror: mirrored,
            fit: RTCVideoViewObjectFit.RTCVideoViewObjectFitContain,
          ),
          if (videoMuted) ...[
            Container(color: Colors.black54),
            Positioned(
              child: Avatar(
                mxContent: avatarUrl,
                name: isLocal
                    ? displayName
                    : Matrix.of(context)
                        .contactsCache
                        .label(wrappedStream.getUser().id),
                size: mainView ? 96 : 48,
                client: matrixClient,
              ),
            ),
          ],
          if (!isScreenSharing)
            Positioned(
              left: 4.0,
              bottom: 4.0,
              child: Icon(
                audioMuted ? Icons.mic_off : Icons.mic,
                color: Colors.white,
                size: 18.0,
              ),
            ),
        ],
      ),
    );
  }
}

class Calling extends StatefulWidget {
  final VoidCallback? onClear;
  final String callId;
  final CallSession call;
  final Client client;

  const Calling({
    required this.call,
    required this.client,
    required this.callId,
    this.onClear,
    super.key,
  });

  @override
  MyCallingPage createState() => MyCallingPage();
}

class MyCallingPage extends State<Calling> {
  Room? get room => call.room;

  /// Caller name as the header shows it: never the raw MXID of a stranger.
  String get displayName => _identity.value.name;

  /// Resolves the caller name once per call (see [CallerIdentityViewModel]).
  late final CallerIdentityViewModel _identity;

  DateTime? _connectedAt;
  Timer? _durationTimer;

  String get callId => widget.callId;

  CallSession get call => widget.call;

  /// Who the call is with. The room of a contact request is not a direct chat
  /// until it is accepted, on neither side, so the call itself and then the
  /// request card are the fallbacks.
  String? get _peerMxid =>
      call.room.directChatMatrixID ??
      call.remoteUserId ??
      roomPartner(call.room);

  MediaStream? get remoteStream {
    if (call.getRemoteStreams.isNotEmpty) {
      return call.getRemoteStreams.first.stream;
    }
    return null;
  }

  bool get isMicrophoneMuted => call.isMicrophoneMuted;

  bool get isLocalVideoMuted => call.isLocalVideoMuted;

  bool get isScreensharingEnabled => call.screensharingEnabled;

  bool get isRemoteOnHold => call.remoteOnHold;

  bool get voiceonly => call.type == CallType.kVoice;

  bool get connected => call.state == CallState.kConnected;

  double? _localVideoHeight;
  double? _localVideoWidth;
  EdgeInsetsGeometry? _localVideoMargin;
  CallState? _state;
  // The SDK starts voice calls on the earpiece (or a headset) and video calls
  // on the loudspeaker.
  late bool _speakerOn = !voiceonly;
  CallStats? _callStats;
  Timer? _statsTimer;
  Timer? _clearTimer;

  /// Gives up on an outgoing call whose invite can't be sent. The SDK itself
  /// starts counting only after it was.
  Timer? _inviteTimer;
  static const _inviteTimeout = Duration(seconds: 20);

  /// How long the end reason stays on the screen.
  static const _endedLinger = Duration(seconds: 2);

  /// When the invite of an outgoing call was sent.
  DateTime? _invitedAt;

  /// The user ended the call on this screen, so they know why it is over.
  bool _hungUp = false;

  /// Why our call didn't go through, shown for [_endedLinger]. Null while it
  /// runs and when there is nothing to explain.
  String? _endReason;

  // Disables the answer FAB after the first tap; the call only leaves
  // kRinging asynchronously, so without this a double tap answers twice.
  bool _answerPressed = false;

  AudioPlayer? _callSoundPlayer;

  // Snapshot of call.isOutgoing taken once in initState.  Using call.isOutgoing
  // directly on every build opens a small window where the SDK may not have
  // fully initialised the direction (e.g. during the async handleNewCall path),
  // causing the callee UI to flash briefly on an outgoing call.
  late final bool _isOutgoing;

  StreamSubscription<CallState>? _callStateSub;
  StreamSubscription<CallStateChange>? _callEventSub;
  StreamSubscription<IncomingDataRequest>? _dataReqSub;
  StreamSubscription<ProactiveShareData>? _proactiveShareSub;
  SharedData? _proactiveShareData;
  DataSharingService? _dataSharingService;
  Map<ShareableField, bool> _cachedSharingPrefs = const {};

  /// Caller-side data requests while ringing, shown inline as the consent
  /// card (queue, ringing-window gate, decline ends the call).
  late final CallConsentViewModel _consent;
  late final InfoRequestViewModel _infoRequest;

  BuildContext? _calleeSheetContext;
  BuildContext? _declineMsgSheetContext;

  VoipPlugin? _voipPlugin;

  /// Fields of our info request the other side declined (call-to-connect
  /// callee). While set, the ended call holds on [PostCallSummary].
  Set<ShareableField>? _declinedFields;

  bool get _holdsOnEnd => PostCallSummaryViewModel.holdsOnEnd(
    declinedFields: _declinedFields,
    everConnected: _connectedAt != null,
  );

  bool get _showsPostCallSummary =>
      _state == CallState.kEnded && _holdsOnEnd;

  // The Calling widget is mounted inside an OverlayEntry that sits above the
  // root Navigator, so pushing a modal route through the outer Navigator (as
  // showModalBottomSheet does by default) renders the sheet underneath the
  // opaque call UI. We host the sheets in a local Navigator instead, which
  // lives inside the OverlayEntry's subtree, so they stack above the call UI.
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final GlobalKey<PIPViewState> _pipKey = GlobalKey<PIPViewState>();

  BuildContext get _sheetHostContext =>
      _navigatorKey.currentState?.overlay?.context ?? context;

  Future<void> _playCallSound() async {
    const path = 'assets/sounds/call.ogg';
    if (kIsWeb || PlatformInfos.isMobile || PlatformInfos.isMacOS) {
      final player = _callSoundPlayer = AudioPlayer();
      // _stopCallSound may run while we're awaiting below (instant answer,
      // hangup during asset load). It nulls the field, so re-check after
      // each await — otherwise we'd start a looping sound nothing owns.
      await player.setAsset(path);
      if (!identical(_callSoundPlayer, player)) {
        await player.dispose();
        return;
      }
      await player.setLoopMode(LoopMode.one);
      if (!identical(_callSoundPlayer, player)) {
        await player.dispose();
        return;
      }
      unawaited(player.play());
    } else {
      Logs().w('Playing sound not implemented for this platform!');
    }
  }

  void _stopCallSound() {
    final player = _callSoundPlayer;
    _callSoundPlayer = null;
    if (player != null) {
      unawaited(player.stop().then((_) => player.dispose()));
    }
  }

  @override
  void initState() {
    super.initState();
    // Capture direction before initialize() so subscriptions and build logic
    // always agree on whether this is an outgoing or incoming call.
    _isOutgoing = call.isOutgoing;
    _voipPlugin = Matrix.of(context).voipPlugin;
    _identity = CallerIdentityViewModel(
      peerMxid: _peerMxid,
      isOutgoing: _isOutgoing,
      contactsCache: Matrix.of(context).contactsCache,
      fallbackName: call.room.getLocalizedDisplayname(),
    );
    _consent = CallConsentViewModel(
      approve: (req, fields) async {
        final service = _dataSharingService;
        if (service == null) throw StateError('No data-sharing service');
        await service.approve(request: req, approvedFields: fields);
      },
      decline: (req) async => _dataSharingService?.decline(req),
      hangUp: () {
        if (!call.callHasEnded) _hangUp();
      },
      readPreferences: () => _cachedSharingPrefs,
    );
    _infoRequest = InfoRequestViewModel(
      request: (fields) async {
        final mxId = _peerMxid;
        final service =
            Matrix.of(context).dataSharingServices[widget.client.clientName];
        if (mxId == null || service == null) {
          return DataSharingErrored(StateError('No data-sharing service'));
        }
        return service.request(callerMatrixId: mxId, fields: fields);
      },
      onDeclined: _onRequestDeclined,
    );
    initialize();
    if (_isOutgoing) {
      _wireDataSharing();
    } else {
      _wireCalleeProactiveReceive();
    }
  }

  void _wireCalleeProactiveReceive() {
    final service = Matrix.of(context)
        .dataSharingServices[widget.client.clientName];
    final caller = _peerMxid;
    if (service == null || caller == null) {
      Logs().w(
        '[DATA-SHARING] _wireCalleeProactiveReceive: no service or caller',
      );
      return;
    }
    Logs().i('[DATA-SHARING] _wireCalleeProactiveReceive: subscribed');
    _proactiveShareSub = service.proactiveShares
        .where((share) => share.fromMatrixId == caller)
        .listen((share) {
          // Used up, so the caller's next call doesn't replay it.
          service.takeProactiveShare(from: caller);
          _onProactiveShare(share);
        });
    // The to-device event often arrives before the dialer widget is built.
    // Replay the cached share immediately if one already arrived.
    final cached = service.takeProactiveShare(from: caller);
    if (cached != null) {
      Logs().i('[DATA-SHARING] _wireCalleeProactiveReceive: replaying cached share from=${cached.fromMatrixId}');
      _onProactiveShare(cached);
    }
  }

  void _onProactiveShare(ProactiveShareData share) {
    Logs().i(
      '[DATA-SHARING] _onProactiveShare: from=${share.fromMatrixId} state=$_state mounted=$mounted isOutgoing=$_isOutgoing',
    );
    if (_isOutgoing) {
      Logs().w('[DATA-SHARING] _onProactiveShare: called on outgoing call — ignoring');
      return;
    }
    if (!mounted) return;
    if (!CallConsentViewModel.inDataSharingWindow(_state)) {
      Logs().i('[DATA-SHARING] _onProactiveShare: dropped — outside window');
      return;
    }
    Logs().i('[DATA-SHARING] _onProactiveShare: showing inline card');
    setState(() => _proactiveShareData = share.data);
  }

  void _wireDataSharing() {
    final matrix = Matrix.of(context);
    final service = matrix.dataSharingServices[widget.client.clientName];
    if (service == null) return;
    _dataSharingService = service;

    // What the peer gets: a contact's individual override, else the global
    // defaults. Overrides can only be changed for contacts, so one still
    // cached for somebody who isn't a contact is a leftover.
    final peerId = _peerMxid;
    final contactId = peerId != null && matrix.contactsCache.isContact(peerId)
        ? peerId
        : null;
    _cachedSharingPrefs =
        (contactId == null
            ? SharingPreferencesCache.read(matrix.store)
            : IndividualSharingStore.effective(matrix.store, contactId)) ??
        const {};
    // Refresh in the background so the next prompt reflects any settings
    // changes the user made on a different device. Best-effort — failures
    // just leave the cache as-is.
    unawaited(
      (contactId == null
              ? SharingPreferencesCache.refresh(matrix.store)
              : IndividualSharingStore.refresh(
                  matrix.store,
                  contactId,
                ).then((result) => result.$1))
          .then(
        (next) {
          if (!mounted) return;
          _cachedSharingPrefs = next;
        },
        onError: (Object e, StackTrace s) =>
            Logs().d('[DATA-SHARING] background prefs refresh failed', e, s),
      ),
    );

    _dataReqSub = service.incomingRequests.listen(_onIncomingDataRequest);
    _autoProactiveShare(service);
  }

  void _autoProactiveShare(DataSharingService service) {
    final calleeId = _peerMxid;
    if (calleeId == null) {
      Logs().i('[DATA-SHARING] _autoProactiveShare: skipped — unknown callee');
      return;
    }
    final enabledFields = _cachedSharingPrefs.entries
        .where((e) => e.value)
        .map((e) => e.key)
        .toSet();
    if (enabledFields.isEmpty) {
      Logs().i('[DATA-SHARING] _autoProactiveShare: skipped — no enabled fields');
      return;
    }
    Logs().i(
      '[DATA-SHARING] _autoProactiveShare: sharing fields=${enabledFields.map((f) => f.wireId).toList()} to=$calleeId',
    );
    unawaited(
      service
          .proactiveShare(calleeMatrixId: calleeId, fields: enabledFields)
          .then(
            (_) {},
            onError: (Object e, StackTrace s) => Logs().w(
              '[DATA-SHARING] proactive share failed callee_id=$calleeId',
              e,
              s,
            ),
          ),
    );
  }

  void _onIncomingDataRequest(IncomingDataRequest req) {
    if (!mounted) return;
    if (!CallConsentViewModel.inDataSharingWindow(_state)) return;
    // A room that just synced has no members in memory yet.
    if (req.fromMatrixId != _peerMxid &&
        !call.room.getParticipants().any((m) => m.id == req.fromMatrixId)) {
      return;
    }
    _consent.enqueue(req);
  }

  Future<String?> _handleApprove(
    IncomingDataRequest req,
    Set<ShareableField> selected,
  ) async {
    final failed = L10n.of(context).dataSharingShareFailed;
    // On success the view model resolves the prompt and the card goes away.
    final ok = await _consent.approve(req, selected);
    return ok ? null : failed;
  }

  /// Sends the decline event (short timeout), then hangs up.
  Future<void> _handleDecline(IncomingDataRequest req) =>
      _consent.decline(req);

  void _abortDataSharingPrompts() {
    _consent.close();
    _infoRequest.close();
    _dismissCalleeSheet();
  }

  void _dismissCalleeSheet() {
    final ctx = _calleeSheetContext;
    _calleeSheetContext = null;
    if (ctx != null && ctx.mounted && Navigator.canPop(ctx)) {
      Navigator.of(ctx).pop();
    }
  }

  void _dismissDeclineMsgSheet() {
    final ctx = _declineMsgSheetContext;
    _declineMsgSheetContext = null;
    if (ctx != null && ctx.mounted && Navigator.canPop(ctx)) {
      Navigator.of(ctx).pop();
    }
  }

  /// Decline-with-message, like WhatsApp / native dialers: lets the callee
  /// pick a quick reply (or write one), then rejects the call and sends the
  /// message into the call's room as a normal text message.
  Future<void> _declineWithMessage() async {
    final message = await showModalBottomSheet<String>(
      context: _sheetHostContext,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetCtx) {
        _declineMsgSheetContext = sheetCtx;
        return const DeclineWithMessageSheet();
      },
    );
    _declineMsgSheetContext = null;
    if (message == null) return;
    // Decline first so the caller stops ringing; the room outlives the call
    // and the overlay, so the send can safely run after.
    final room = call.room;
    _hangUp();
    unawaited(
      room.sendTextEvent(message).then(
        (_) {},
        onError: (Object e, StackTrace s) =>
            Logs().w('[VOIP] decline-with-message send failed', e, s),
      ),
    );
  }

  Future<void> _showRequestInfoSheet() async {
    if (_peerMxid == null) return;
    final service =
        Matrix.of(context).dataSharingServices[widget.client.clientName];
    if (service == null || _infoRequest.value.isWaiting) return;
    Set<ShareableField>? fields;
    try {
      // The sheet only picks the fields; the waiting state, the shared
      // details and errors show on the call screen.
      fields = await showModalBottomSheet<Set<ShareableField>>(
        context: _sheetHostContext,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (sheetCtx) {
          _calleeSheetContext = sheetCtx;
          return const DataSharingRequestSheet();
        },
      );
    } finally {
      _calleeSheetContext = null;
    }
    if (fields == null || !mounted) return;
    if (!CallConsentViewModel.inDataSharingWindow(_state)) return;
    await _infoRequest.send(fields);
  }

  /// The other side declined our info request; they end the call next.
  void _onRequestDeclined(Set<ShareableField> fields) {
    if (!mounted || _isOutgoing || _connectedAt != null || fields.isEmpty) {
      return;
    }
    _voipPlugin?.holdOverlayAfterEnd(callId);
    setState(() => _declinedFields = fields);
    // The hang-up may have been handled first: stop the pending auto-close.
    if (_state == CallState.kEnded) {
      _clearTimer?.cancel();
      _clearTimer = null;
    }
  }

  /// Done on the post-call summary: the normal overlay close.
  void _closePostCallSummary() {
    _voipPlugin?.releaseOverlayHold(callId);
    widget.onClear?.call();
  }

  void initialize() {
    final call = this.call;
    _callStateSub = call.onCallStateChanged.stream.listen(_handleCallState);
    _callEventSub = call.onCallEventChanged.stream.listen((event) {
      if (event == CallStateChange.kFeedsChanged) {
        unawaited(call.tryRemoveStopedStreams());
        setState(() {});
      } else if (event == CallStateChange.kLocalHoldUnhold ||
          event == CallStateChange.kRemoteHoldUnhold) {
        setState(() {});
        Logs().i(
          'Call hold event: local ${call.localHold}, remote ${call.remoteOnHold}',
        );
      }
    });
    _state = call.state;
    if (_state == CallState.kConnected) {
      unawaited(_preferHeadsetForVideo());
      _startDurationTimer();
    }
    if (_isOutgoing) {
      if (_state == CallState.kInviteSent) {
        _onInviteSent();
      } else if (_isBeforeInvite(_state)) {
        _inviteTimer = Timer(_inviteTimeout, () {
          if (_isBeforeInvite(call.state)) {
            unawaited(call.hangup(reason: CallErrorCode.iceTimeout));
          }
        });
      }
    }

    try {
      // Enable wakelock for all call types to prevent CPU sleep dropping audio
      unawaited(WakelockPlus.enable());
    } catch (_) {}
  }

  static bool _isBeforeInvite(CallState? state) =>
      state == CallState.kFledgling ||
      state == CallState.kWaitLocalMedia ||
      state == CallState.kCreateOffer;

  void _onInviteSent() {
    _inviteTimer?.cancel();
    _invitedAt = DateTime.now();
    // Not before: until now nothing could ring on the other side.
    unawaited(_playCallSound());
  }

  /// The SDK forces the loudspeaker for video calls, also when a headset is
  /// connected. Gives the sound back to the headset.
  Future<void> _preferHeadsetForVideo() async {
    if (voiceonly || kIsWeb) return;
    try {
      await Helper.setSpeakerphoneOnButPreferBluetooth();
      final outputs = await Helper.audiooutputs;
      // Android device kinds and iOS port types of what is built in.
      const builtIn = {'speaker', 'earpiece', 'Speaker', 'Receiver'};
      final headset = outputs.any((o) => !builtIn.contains(o.groupId));
      if (mounted) setState(() => _speakerOn = !headset);
    } catch (e, s) {
      Logs().w('[VOIP] audio route for the video call failed', e, s);
    }
  }

  /// What to tell the caller about a call that didn't go through.
  String? _endReasonText(L10n l10n) {
    if (!_isOutgoing || _hungUp) return null;
    switch (call.hangupReason) {
      case CallErrorCode.iceFailed:
      case CallErrorCode.iceTimeout:
      case CallErrorCode.localOfferFailed:
      case CallErrorCode.setLocalDescription:
      case CallErrorCode.setRemoteDescription:
      case CallErrorCode.createAnswer:
      case CallErrorCode.unknownDevice:
      case CallErrorCode.unknownError:
        return l10n.callEndNoConnection;
      case CallErrorCode.userBusy:
        return l10n.callEndBusy;
      case CallErrorCode.inviteTimeout:
      // The other phone couldn't open its microphone.
      case CallErrorCode.userMediaFailed:
        return l10n.callEndNoAnswer;
      case CallErrorCode.answeredElsewhere:
      case CallErrorCode.replaced:
      case CallErrorCode.transferred:
        return null;
      case CallErrorCode.userHangup:
      case null:
        if (_connectedAt != null) return null;
        // The other phone stops ringing after 60 seconds too, which reaches
        // us as an ordinary hang-up.
        final invitedAt = _invitedAt;
        final rangOut =
            invitedAt != null &&
            DateTime.now().difference(invitedAt) > const Duration(seconds: 55);
        return rangOut ? l10n.callEndNoAnswer : l10n.callEndDeclined;
    }
  }

  void _showEndReason() {
    final reason = _endReason = _endReasonText(L10n.of(context));
    if (reason == null) return;
    if (_isFloating) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(reason)));
    } else {
      _voipPlugin?.holdOverlayAfterEnd(callId);
    }
  }

  void cleanUp() {
    _stopCallSound();
    _stopStatsPolling();
    _stopDurationTimer();
    _inviteTimer?.cancel();
    _clearTimer?.cancel();
    // A declined info request holds the ended call on the summary instead.
    _clearTimer = _holdsOnEnd
        ? null
        : Timer(_endedLinger, () => widget.onClear?.call());
    try {
      unawaited(WakelockPlus.disable());
    } catch (_) {}
  }

  void _startStatsPolling() {
    _statsTimer?.cancel();
    _statsTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
      final pc = call.pc;
      if (pc == null) return;
      final stats = await CallStats.fromPeerConnection(pc);
      if (mounted) setState(() => _callStats = stats);
    });
  }

  /// Ticks the call duration in the caller header once a second.
  void _startDurationTimer() {
    _connectedAt ??= DateTime.now();
    _durationTimer?.cancel();
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  void _stopDurationTimer() {
    _durationTimer?.cancel();
    _durationTimer = null;
  }

  void _stopStatsPolling() {
    _statsTimer?.cancel();
    _statsTimer = null;
    if (_callStats == null) return;
    _callStats = null;
    // Rebuild so the debug overlay disappears immediately instead of lingering
    // until the next unrelated setState. Deferred to a post-frame callback so
    // this stays safe when called from dispose()/cleanUp() teardown.
    if (mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    // The sound normally stops on kConnected/kEnded, but an overlay removed
    // without a state transition would leave it looping.
    _stopCallSound();
    _stopStatsPolling();
    _stopDurationTimer();
    _identity.dispose();
    _inviteTimer?.cancel();
    _clearTimer?.cancel();
    _clearTimer = null;
    _voipPlugin?.releaseOverlayHold(callId);
    _callStateSub?.cancel();
    _callStateSub = null;
    _callEventSub?.cancel();
    _callEventSub = null;
    _dataReqSub?.cancel();
    _dataReqSub = null;
    _proactiveShareSub?.cancel();
    _proactiveShareSub = null;
    _abortDataSharingPrompts();
    _consent.dispose();
    _infoRequest.dispose();
    _dismissDeclineMsgSheet();
    super.dispose();
    // Only tear down the call's media/peer connection when the call is
    // actually over. Every SDK end path (hangup, reject, errors) goes through
    // terminate(), which already runs cleanUp() itself — so for a live call
    // this would destroy the peer connection just because the overlay widget
    // was unmounted (e.g. an OEM activity re-create).
    if (call.callHasEnded) {
      unawaited(call.cleanUp());
    }
  }

  void _resizeLocalVideo(Orientation orientation) {
    final shortSide = min(
      MediaQuery.sizeOf(context).width,
      MediaQuery.sizeOf(context).height,
    );
    _localVideoMargin = remoteStream != null
        ? const EdgeInsets.only(top: 20.0, right: 20.0)
        : EdgeInsets.zero;
    _localVideoWidth = remoteStream != null
        ? shortSide / 3
        : MediaQuery.sizeOf(context).width;
    _localVideoHeight = remoteStream != null
        ? shortSide / 4
        : MediaQuery.sizeOf(context).height;
  }

  void _handleCallState(CallState state) {
    Logs().v('CallingPage::handleCallState: ${state.toString()}');
    // The SDK may go on setting up a call that ended meanwhile (see
    // VoipPlugin.handleNewCall) and then report it as ringing again.
    if (_state == CallState.kEnded) return;
    if ({CallState.kConnected, CallState.kEnded}.contains(state)) {
      HapticFeedback.heavyImpact();
    }

    if (_isOutgoing && state == CallState.kInviteSent) _onInviteSent();

    if (state == CallState.kConnected) {
      _stopCallSound();
      // Only once: an ICE restart connects again, and by then the user may
      // have chosen otherwise.
      if (_connectedAt == null) unawaited(_preferHeadsetForVideo());
      if (kDebugMode) _startStatsPolling();
      _startDurationTimer();
      // A call that connected ends normally, even after a decline.
      if (_declinedFields != null) {
        _declinedFields = null;
        _voipPlugin?.releaseOverlayHold(callId);
      }
    }

    // Answering a call-to-connect call accepts the request and refreshes the
    // contacts cache; pick that up so the header drops the stranger styling.
    _identity.refreshContactStatus();

    // The data-sharing window is only open while the call is pre-answer.
    // Once the callee answers, or the call ends, drop any pending prompts
    // and the consent card; the callee will time out.
    if (!CallConsentViewModel.inDataSharingWindow(state)) {
      _abortDataSharingPrompts();
    }

    // The decline-with-message sheet only makes sense while still ringing
    // (the call may have been answered via the callkit notification or
    // ended by the caller while the sheet was open).
    if (state != CallState.kRinging) {
      _dismissDeclineMsgSheet();
    }

    if (mounted) {
      setState(() {
        _state = state;
        if (_state == CallState.kEnded) {
          _showEndReason();
          cleanUp();
        }
      });
    }
  }

  /// An incoming call that already rings while the SDK still opens the
  /// microphone (possibly with a permission dialog). It can be declined, but
  /// not answered yet.
  bool get _isIncomingSetup =>
      !_isOutgoing && call.state == CallState.kFledgling;

  /// Accepted here or in callkit, before the call has left the ringing state.
  bool get _isAnswering =>
      !_isOutgoing &&
      (_state == CallState.kRinging || _state == CallState.kFledgling) &&
      (_answerPressed || (_voipPlugin?.isAnswering(callId) ?? false));

  void _answerCall() {
    if (_answerPressed) return;
    setState(() => _answerPressed = true);
    _stopCallSound();
    UserMediaManager().stopRingingTone();
    unawaited(RingerVibration.stop());
    // Notify the VoIP plugin so it can start the microphone-type foreground
    // service. Doing this here (on user interaction) avoids the Android 14+
    // FOREGROUND_SERVICE_MICROPHONE SecurityException that fires when the
    // service is started while the call is still ringing in the background.
    final voipPlugin = Matrix.of(context).voipPlugin;
    if (voipPlugin != null) {
      unawaited(voipPlugin.onCallAnswered(call));
    }
    // If answering in a locked contact-request delivery room, also accept the
    // contact request so the room unlocks and both sides become contacts.
    // Only fires on the callee side (_isOutgoing == false). Routed through
    // the plugin so overlapping answer paths can't accept twice.
    if (!_isOutgoing && voipPlugin != null) {
      unawaited(voipPlugin.acceptContactRequestForCall(call));
    }
    // Route through the plugin's answer funnel so this can't race the callkit
    // notification action into a second answer() on the same call.
    final answerFuture =
        voipPlugin != null ? voipPlugin.answerCall(call) : call.answer();
    unawaited(
      answerFuture.catchError(
        (Object e, StackTrace s) => Logs().e('[VOIP] call.answer() failed', e, s),
      ),
    );
  }

  void _hangUp() {
    _hungUp = true;
    _stopCallSound();
    UserMediaManager().stopRingingTone();
    unawaited(RingerVibration.stop());
    final future = call.isRinging || _isIncomingSetup
        ? call.reject()
        : call.hangup(reason: CallErrorCode.userHangup);
    unawaited(
      future.catchError(
        (Object e, StackTrace s) => Logs().e('[VOIP] _hangUp() failed', e, s),
      ),
    );
  }

  void _muteMic() {
    setState(() {
      call.setMicrophoneMuted(!call.isMicrophoneMuted);
    });
  }

  void _muteCamera() {
    setState(() {
      call.setLocalVideoMuted(!call.isLocalVideoMuted);
    });
  }

  Future<void> _switchCamera() async {
    if (call.localUserMediaStream != null) {
      await Helper.switchCamera(
        call.localUserMediaStream!.stream!.getVideoTracks().first,
      );
    }
    if (!mounted) return;
    setState(() {});
  }

  void _switchSpeaker() {
    setState(() {
      _speakerOn = !_speakerOn;
      Helper.setSpeakerphoneOn(_speakerOn);
    });
  }

  /// Bottom controls for every state except incoming ringing, which
  /// [IncomingCallView] renders (Decline / Accept).
  Widget? _buildControls(BuildContext context) {
    final l10n = L10n.of(context);

    Widget hangupButton(String caption) => CallButton(
      key: const Key('DialerHangup'),
      kind: CallButtonKind.refuse,
      caption: caption,
      onPressed: _state == CallState.kEnded ? null : _hangUp,
    );
    final muteMicButton = CallControlToggle(
      key: const Key('DialerMuteMic'),
      icon: TwIcons.microphoneOff,
      on: isMicrophoneMuted,
      onPressed: _muteMic,
      tooltip: l10n.muteMicrophone,
    );
    final switchSpeakerButton = CallControlToggle(
      key: const Key('DialerSpeaker'),
      icon: TwIcons.speaker,
      on: _speakerOn,
      onPressed: _switchSpeaker,
      tooltip: l10n.speakerphone,
    );
    final switchCameraButton = CallControlToggle(
      materialIcon: Icons.switch_camera,
      on: false,
      onPressed: () => unawaited(_switchCamera()),
      tooltip: l10n.switchCamera,
    );
    final muteCameraButton = CallControlToggle(
      materialIcon: isLocalVideoMuted ? Icons.videocam_off : Icons.videocam,
      on: isLocalVideoMuted,
      onPressed: _muteCamera,
      tooltip: l10n.turnOffCamera,
    );

    Widget row(List<Widget> children) => Wrap(
      alignment: WrapAlignment.center,
      spacing: 24,
      runSpacing: 16,
      children: children,
    );

    if (_isAnswering) return hangupButton(l10n.decline);
    switch (_state) {
      case CallState.kRinging:
        // Incoming ringing is IncomingCallView (Decline / Accept).
        return _isOutgoing
            ? row([muteMicButton, hangupButton(l10n.decline), switchSpeakerButton])
            : null;
      // Setting up an outgoing call takes as long as the network does.
      case CallState.kFledgling:
      case CallState.kWaitLocalMedia:
      case CallState.kCreateOffer:
      case CallState.kInviteSent:
      case CallState.kCreateAnswer:
      case CallState.kConnecting:
        // answer() was already called — don't show the answer button again.
        return hangupButton(l10n.decline);
      case CallState.kConnected:
        return row([
          muteMicButton,
          switchSpeakerButton,
          if (!voiceonly && !kIsWeb) switchCameraButton,
          if (!voiceonly) muteCameraButton,
          hangupButton(l10n.hangUp),
        ]);
      case CallState.kEnded:
        return hangupButton(l10n.hangUp);
      case CallState.kEnding:
      case null:
        return null;
    }
  }

  CallerHeaderStatus _headerStatus() => switch (_state) {
    _ when _isAnswering => CallerHeaderStatus.connecting,
    CallState.kRinging || CallState.kInviteSent =>
      _isOutgoing ? CallerHeaderStatus.ringing : CallerHeaderStatus.incoming,
    CallState.kConnected => CallerHeaderStatus.connected,
    CallState.kEnded => CallerHeaderStatus.ended,
    CallState.kEnding => CallerHeaderStatus.none,
    _ => CallerHeaderStatus.connecting,
  };

  Widget? _buildOnHoldNotice(BuildContext context) {
    var title = '';
    if (call.localHold) {
      title = L10n.of(context).callHeldByOther(displayName);
    } else if (call.remoteOnHold) {
      title = L10n.of(context).callHeldByYou;
    } else {
      return null;
    }
    final tokens = TrustworkTokens.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.pause, size: 48.0, color: tokens.onSurfaceStrong),
        Text(
          title,
          textAlign: TextAlign.center,
          style: tokens.heads.copyWith(color: tokens.onSurfaceStrong),
        ),
      ],
    );
  }

  /// Non-floating call UI over the background / video.
  Widget _buildCallLayout(
    BuildContext context,
    CallerIdentity identity,
    VoidCallback onMinimize,
  ) {
    final l10n = L10n.of(context);
    final callerMxId = _peerMxid;
    final canRequestInfo = callerMxId != null;
    // Decline-with-message is only offered when the caller is already a
    // contact. On a call-to-connect delivery call the caller is a stranger and
    // the room is still locked behind an unaccepted contact request — sending
    // a free-text decline into it would bypass the accept gate and drop a
    // message the two parties aren't yet connected to exchange. Those callers
    // get a plain decline instead. (A non-contact can only reach the callee via
    // call-to-connect, so "not a contact" is a reliable proxy for "locked
    // delivery room" without an async stamp scan.) IncomingCallView also
    // requires identity.isContact (decision C2 (a)).
    final canDeclineWithMessage = callerMxId != null &&
        Matrix.of(context).contactsCache.isContact(callerMxId);
    // What the caller shared up front plus what they handed over on request:
    // both show on the call screen, never in a sheet.
    final shareData = ShareableField.merge(
      _proactiveShareData,
      _infoRequest.value.data,
    );
    final peer = identity.peerMxid;
    final avatarUrl = peer == null || !identity.isContact
        ? null
        : call.room.unsafeGetUserFromMemoryOrFallback(peer).avatarUrl;

    final declined = _declinedFields;
    if (_showsPostCallSummary && declined != null) {
      return PostCallSummary(
        key: ValueKey('PostCallSummary-$callId'),
        identity: identity,
        declinedFields: declined.toList(),
        country: shareData?.country,
        avatarUrl: avatarUrl,
        client: widget.client,
        createViewModel: () => PostCallSummaryViewModel(
          isContact: identity.isContact,
          loadRequestId: () async =>
              _voipPlugin?.contactRequestIdForCall(call),
          onClose: _closePostCallSummary,
        ),
      );
    }

    if (!_isOutgoing &&
        !_isAnswering &&
        (_state == CallState.kRinging || _state == CallState.kFledgling)) {
      return IncomingCallView(
        identity: identity,
        sharedData: shareData,
        onMinimize: onMinimize,
        onDecline: _hangUp,
        // answer() needs the microphone, which is open from kRinging on.
        onAnswer: _state == CallState.kRinging ? _answerCall : null,
        onRequestInfo:
            canRequestInfo ? () => unawaited(_showRequestInfoSheet()) : null,
        infoRequestStatus: _infoRequest.value.status,
        onMessage: canDeclineWithMessage
            ? () => unawaited(_declineWithMessage())
            : null,
        avatarUrl: avatarUrl,
        client: widget.client,
      );
    }

    final onHoldNotice = _buildOnHoldNotice(context);
    final prompt = _isOutgoing ? _consent.value : null;
    final consentCard = prompt == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(top: DataSharingApprovalCard.callScreenTopGap),
            child: DataSharingApprovalCard(
              key: ValueKey(prompt.request.requestId),
              fields: prompt.request.fields.toList(),
              defaults: prompt.defaults,
              onShare: (selected) => _handleApprove(prompt.request, selected),
              onDecline: () => _handleDecline(prompt.request),
            ),
          );
    // Connected video calls keep the streams full-bleed: no caller header.
    final showHeader = voiceonly || !connected || onHoldNotice != null;
    final connectedAt = _connectedAt;
    return CallScreenLayout(
      onMinimize: _state == CallState.kEnded ? null : onMinimize,
      header: showHeader
          ? CallerHeader(
              identity: identity,
              status: _headerStatus(),
              endReason: _endReason,
              duration: connectedAt == null
                  ? null
                  : DateTime.now().difference(connectedAt),
              country: shareData?.country,
              avatarUrl: avatarUrl,
              client: widget.client,
            )
          : null,
      belowHeader: [?consentCard, ?onHoldNotice],
      sharesCard: shareData != null &&
              CallerSharesCard.rowsFor(shareData, l10n).isNotEmpty
          ? CallerSharesCard(data: shareData)
          : null,
      controls: _buildControls(context),
    );
  }

  List<Widget> _buildContent(Orientation orientation, bool isFloating) {
    final stackWidgets = <Widget>[];

    final call = this.call;
    if (call.callHasEnded) {
      return stackWidgets;
    }

    // On hold: no streams; the notice is part of the call layout
    // (_buildOnHoldNotice).
    if (call.localHold || call.remoteOnHold) {
      return stackWidgets;
    }

    var primaryStream =
        call.remoteScreenSharingStream ??
        call.localScreenSharingStream ??
        call.remoteUserMediaStream ??
        call.localUserMediaStream;

    if (!connected) {
      primaryStream = call.localUserMediaStream;
    }

    if (primaryStream != null) {
      stackWidgets.add(
        Center(
          child: _StreamView(
            primaryStream,
            mainView: true,
            matrixClient: widget.client,
          ),
        ),
      );
    }

    if (isFloating || !connected) {
      return stackWidgets;
    }

    _resizeLocalVideo(orientation);

    if (call.getRemoteStreams.isEmpty) {
      return stackWidgets;
    }

    final secondaryStreamViews = <Widget>[];

    if (call.remoteScreenSharingStream != null) {
      // The remote may be sharing their screen without also publishing a
      // camera stream — only render the picture-in-picture user view when it
      // actually exists.
      final remoteUserMediaStream = call.remoteUserMediaStream;
      if (remoteUserMediaStream != null) {
        secondaryStreamViews.add(
          SizedBox(
            width: _localVideoWidth,
            height: _localVideoHeight,
            child: _StreamView(
              remoteUserMediaStream,
              matrixClient: widget.client,
            ),
          ),
        );
        secondaryStreamViews.add(const SizedBox(height: 10));
      }
    }

    final localStream =
        call.localUserMediaStream ?? call.localScreenSharingStream;
    if (localStream != null && !isFloating) {
      secondaryStreamViews.add(
        SizedBox(
          width: _localVideoWidth,
          height: _localVideoHeight,
          child: _StreamView(localStream, matrixClient: widget.client),
        ),
      );
      secondaryStreamViews.add(const SizedBox(height: 10));
    }

    final remoteUserMediaStream = call.remoteUserMediaStream;
    if (call.localScreenSharingStream != null &&
        !isFloating &&
        remoteUserMediaStream != null) {
      secondaryStreamViews.add(
        SizedBox(
          width: _localVideoWidth,
          height: _localVideoHeight,
          child: _StreamView(
            remoteUserMediaStream,
            matrixClient: widget.client,
          ),
        ),
      );
      secondaryStreamViews.add(const SizedBox(height: 10));
    }

    if (secondaryStreamViews.isNotEmpty) {
      stackWidgets.add(
        Container(
          padding: const EdgeInsets.only(top: 20, bottom: 120),
          alignment: Alignment.bottomRight,
          child: Container(
            width: _localVideoWidth,
            margin: _localVideoMargin,
            child: Column(children: secondaryStreamViews),
          ),
        ),
      );
    }

    return stackWidgets;
  }

  bool get _isFloating => _pipKey.currentState?.isFloating ?? false;

  /// System back. The overlay is not part of the app's routes, so Back would
  /// otherwise act on the page hidden under the call. Minimized, the call
  /// leaves Back to that page.
  Future<bool> _onSystemBack() async {
    if (_isFloating) return false;
    // Closes an open sheet, or ends up in [_onBackOnCallScreen].
    return await _navigatorKey.currentState?.maybePop() ?? false;
  }

  void _onBackOnCallScreen(bool didPop, Object? _) {
    if (didPop) return;
    if (_state != CallState.kEnded) {
      _pipKey.currentState?.setFloating(true);
    } else if (!_holdsOnEnd) {
      widget.onClear?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BackButtonListener(
      onBackButtonPressed: _onSystemBack,
      child: Navigator(
        key: _navigatorKey,
        onGenerateRoute: (settings) => PageRouteBuilder<void>(
          settings: settings,
          pageBuilder: (_, _, _) => _buildCallScreen(),
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
        ),
      ),
    );
  }

  /// PiP keeps a dark translucent backdrop so the small stream stays legible.
  static Color pipBackgroundFor(TrustworkTokens tokens) =>
      tokens.black.withValues(alpha: 0.87);

  Widget _buildCallScreen() {
    return PIPView(
      key: _pipKey,
      builder: (context, isFloating) {
        final tokens = TrustworkTokens.of(context);
        void minimize() => PIPView.of(context)?.setFloating(true);
        // The summary needs the full screen (Done is the only way out).
        if (isFloating && _showsPostCallSummary) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) PIPView.of(context)?.setFloating(false);
          });
        }
        final screen = Scaffold(
          resizeToAvoidBottomInset: !isFloating,
          body: OrientationBuilder(
            builder: (BuildContext context, Orientation orientation) {
              // Voice calls render no video: the gradient covers the (still
              // mounted) stream views so audio renderers stay alive. Video
              // calls draw the streams full-bleed over the gradient.
              final coverStreams = !isFloating && voiceonly;
              final background = isFloating
                  ? ColoredBox(color: pipBackgroundFor(tokens))
                  : const TrustworkBackground();
              return SizedBox.expand(
                child: Stack(
                  children: [
                    if (!coverStreams) Positioned.fill(child: background),
                    ..._buildContent(orientation, isFloating),
                    if (coverStreams) Positioned.fill(child: background),
                    if (!isFloating)
                      Positioned.fill(
                        child: ListenableBuilder(
                          listenable: Listenable.merge([
                            _identity,
                            _consent,
                            _infoRequest,
                          ]),
                          builder: (context, _) => _buildCallLayout(
                            context,
                            _identity.value,
                            minimize,
                          ),
                        ),
                      ),
                    if (!isFloating && kDebugMode && _callStats != null)
                      Positioned(
                        top: 24.0,
                        right: 12.0,
                        child: StatsOverlay(stats: _callStats!),
                      ),
                  ],
                ),
              );
            },
          ),
        );
        // Also tells Android (predictive back) that Back is for the app, even
        // when the page under the call has nowhere to go.
        return PopScope(
          canPop: isFloating,
          onPopInvokedWithResult: _onBackOnCallScreen,
          child: screen,
        );
      },
    );
  }
}
