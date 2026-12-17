// ignore_for_file: depend_on_referenced_packages

import 'dart:async';

import 'package:flutter/widgets.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webrtc_interface/webrtc_interface.dart';

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/utils/call_history/call_history_service.dart';
import 'package:fluffychat/utils/voip/background_call_service.dart';
import 'package:fluffychat/utils/voip/call_event_buffer.dart';
import 'package:fluffychat/utils/voip_plugin.dart';
import '../trustwork_test_helpers.dart';
import 'call_test_helpers.dart';
import 'fake_webrtc.dart';

/// The real plugin with the real SDK, without WebRTC and the call screen.
class TestVoipPlugin extends VoipPlugin {
  TestVoipPlugin(super.matrix);

  final connection = FakePeerConnection();
  final media = FakeMediaDevices();

  /// The calls whose screen was opened, and whether it opened `ringing` (the
  /// SDK may still be opening the microphone) or in which other state.
  final screens = <String>[];
  String? _shown;

  /// How often the in-app ringtone was started in front.
  int tones = 0;

  @override
  MediaDevices get mediaDevices => media;

  @override
  Future<RTCPeerConnection> createPeerConnection(
    Map<String, dynamic> configuration, [
    Map<String, dynamic> constraints = const {},
  ]) async => connection;

  @override
  Future<void> playRingtone() async {
    if (!background) tones++;
  }

  @override
  Future<void> stopRingtone() async {}

  @override
  void addCallingOverlay(String callId, CallSession call) {
    if (_shown == callId) return;
    _shown = callId;
    final rings = call.isRinging || call.state == CallState.kFledgling;
    screens.add('$callId ${rings ? 'ringing' : call.state.name}');
  }

  @override
  Future<void> handleCallEnded(CallSession session) {
    if (_shown == session.callId) _shown = null;
    return super.handleCallEnded(session);
  }
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late Client client;
  late Room room;
  late FakeCallkit callkit;

  void setLifecycle(AppLifecycleState state) =>
      binding.handleAppLifecycleStateChanged(state);

  Future<void> settle() => Future<void>.delayed(const Duration(seconds: 1));

  TestVoipPlugin openApp() {
    setLifecycle(AppLifecycleState.resumed);
    final plugin = TestVoipPlugin(TestMatrixState(client: client));
    addTearDown(plugin.dispose);
    return plugin;
  }

  MatrixEvent candidates(String callId) => callEvent(
    EventTypes.CallCandidates,
    callId,
    content: {
      'candidates': [
        {'candidate': 'candidate:1', 'sdpMid': '0', 'sdpMLineIndex': 0},
      ],
    },
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppSettings.init(loadWebConfigFile: false);
    BackgroundCallService.reset(supported: true);
    callkit = FakeCallkit();
    (client, room) = await prepareCallClient();
    CallEventBuffer.of(client);
    FakeMatrixApi.calledEndpoints.clear();
  });

  tearDown(() async {
    BackgroundCallService.reset();
    await client.dispose();
  });

  /// A push has started the killed app, without a GUI, and callkit rings.
  Future<void> ringWithoutGui(String callId) async {
    setLifecycle(AppLifecycleState.detached);
    BackgroundCallService.instance.start(client);
    final invite = callEvent(EventTypes.CallInvite, callId);
    await BackgroundCallService.instance.onInvitePush(
      Event.fromMatrixEvent(invite, room),
      callerName: 'Bob',
    );
    await receive(room, [invite]);
  }

  test('answers a call accepted before the GUI was there', () async {
    await ringWithoutGui('call');
    await receive(room, [candidates('call')]);
    await callkit.accept('call');

    final plugin = openApp();
    await settle();

    expect(sentCallEvents(), ['m.call.answer call']);
    expect(plugin.connection.candidates, hasLength(1));
    expect(plugin.screens, ['call kConnecting']);
    expect(callkit.active, isNotEmpty, reason: 'it shows the ongoing call');
  });

  test('answers a call accepted before the process was there', () async {
    callkit.active['call'] = {'id': 'call', 'isAccepted': true};
    await receive(room, [callEvent(EventTypes.CallInvite, 'call')]);

    openApp();
    await settle();

    expect(sentCallEvents(), ['m.call.answer call']);
  });

  test('never answers a call other than the accepted one', () async {
    callkit.active['accepted'] = {'id': 'accepted', 'isAccepted': true};

    final plugin = openApp();
    await receive(room, [callEvent(EventTypes.CallInvite, 'other')]);
    await settle();

    expect(sentCallEvents(), isEmpty);
    expect(plugin.screens, ['other ringing']);
  });

  test('rings in the app opened by its icon, without callkit', () async {
    await ringWithoutGui('call');

    final plugin = openApp();
    await settle();

    expect(plugin.screens, ['call ringing']);
    expect(callkit.count('hideCallkitIncoming', 'call'), 1);
    expect(sentCallEvents(), isEmpty);
  });

  test('a call that ended before the GUI was there stays silent', () async {
    await ringWithoutGui('call');
    await receive(room, [callEvent(EventTypes.CallHangup, 'call')]);

    final plugin = openApp();
    await settle();

    expect(plugin.screens, isEmpty);
    expect(callkit.ringing, isEmpty);
    expect(sentCallEvents(), isEmpty);
  });

  test('rings for a call that follows a missed one in the same sync', () async {
    final plugin = openApp();
    await receive(room, [
      callEvent(EventTypes.CallInvite, 'old', age: const Duration(minutes: 5)),
      callEvent(EventTypes.CallHangup, 'old', age: const Duration(minutes: 4)),
      callEvent(EventTypes.CallInvite, 'new'),
    ]);
    await settle();
    expect(plugin.screens, ['new ringing']);
  });

  test('a declined call is rejected once and does not ring', () async {
    await ringWithoutGui('call');
    await callkit.decline('call');

    final plugin = openApp();
    await settle();

    expect(plugin.screens, isEmpty);
    expect(sentCallEvents(), ['m.call.reject call']);
  });

  group('in the background', () {
    /// The process is alive, and both the SDK and callkit ring.
    Future<TestVoipPlugin> ringInBackground(String callId) async {
      final plugin = openApp();
      setLifecycle(AppLifecycleState.paused);
      final invite = callEvent(EventTypes.CallInvite, callId);
      await receive(room, [invite]);
      await BackgroundCallService.instance.onInvitePush(
        Event.fromMatrixEvent(invite, room),
        callerName: 'Bob',
      );
      await settle();
      expect(callkit.ringing, [callId]);
      expect(BackgroundCallService.instance.needsSync(client), isTrue);
      return plugin;
    }

    test('declining on callkit rejects the call', () async {
      final plugin = await ringInBackground('call');
      await callkit.decline('call');
      await settle();
      expect(sentCallEvents(), ['m.call.reject call']);
      expect(plugin.hasCall('call'), isFalse);
      expect(callkit.count('showMissCallNotification', 'call'), 0);
    });

    test('a hangup is a missed call, not a decline', () async {
      final plugin = await ringInBackground('call');
      await receive(room, [callEvent(EventTypes.CallHangup, 'call')]);
      await settle();
      expect(plugin.hasCall('call'), isFalse);
      expect(callkit.ringing, isEmpty);
      expect(callkit.count('showMissCallNotification', 'call'), 1);
      expect(sentCallEvents(), isEmpty);
      expect(BackgroundCallService.instance.needsSync(client), isFalse);
    });

    test('opening the app moves the ringing from callkit to it', () async {
      final plugin = await ringInBackground('call');
      expect(plugin.tones, 0);
      setLifecycle(AppLifecycleState.resumed);
      await settle();
      expect(callkit.count('hideCallkitIncoming', 'call'), 1);
      expect(plugin.tones, 1);
      expect(plugin.hasCall('call'), isTrue);
      expect(sentCallEvents(), isEmpty);
    });

    test('a call that rang in the app until it was left is missed', () async {
      openApp();
      await receive(room, [callEvent(EventTypes.CallInvite, 'call')]);
      await settle();
      setLifecycle(AppLifecycleState.paused);
      await receive(room, [callEvent(EventTypes.CallHangup, 'call')]);
      await settle();
      expect(callkit.count('showMissCallNotification', 'call'), 1);
    });
  });

  test('hangs up from the ongoing-call notification', () async {
    await ringWithoutGui('call');
    await callkit.accept('call');
    final plugin = openApp();
    await settle();
    setLifecycle(AppLifecycleState.paused);
    expect(await isSyncing(), isTrue);
    FakeMatrixApi.calledEndpoints.clear();

    await callkit.hangUp('call');
    await settle();
    expect(sentCallEvents(), contains('m.call.hangup call'));
    expect(plugin.hasCall('call'), isFalse);
    expect(await isSyncing(), isFalse);
  });

  group('while the SDK is creating the call', () {
    // Both batches are there before it has a session.
    void receiveBoth(MatrixEvent second) {
      final invite = callEvent(EventTypes.CallInvite, 'call');
      client.onCallEvents
        ..add([Event.fromMatrixEvent(invite, room)])
        ..add([Event.fromMatrixEvent(second, room)]);
    }

    test('candidates are not lost', () async {
      final plugin = openApp();
      receiveBoth(candidates('call'));
      await settle();
      await plugin.answerCall(plugin.voip.calls.values.single);
      // WebRTC ignores one it already has.
      expect(plugin.connection.candidates, isNotEmpty);
    });

    test('a hangup is not lost', () async {
      final plugin = openApp();
      receiveBoth(callEvent(EventTypes.CallHangup, 'call'));
      await settle();
      expect(plugin.screens, isEmpty);
      expect(plugin.currentCallId, isNull);
      expect(sentCallEvents(), isEmpty);
    });
  });

  test('a hangup during the microphone prompt does not ring later', () async {
    final plugin = openApp();
    plugin.media.prompt = Completer();
    await receive(room, [callEvent(EventTypes.CallInvite, 'call')]);
    await settle();
    expect(plugin.screens, ['call ringing']);
    await receive(room, [callEvent(EventTypes.CallHangup, 'call')]);
    await settle();

    plugin.media.prompt!.complete();
    await settle();
    expect(plugin.screens, ['call ringing'], reason: 'it does not come back');
    expect(plugin.currentCallId, isNull);
    expect(sentCallEvents(), isEmpty);
  });

  test('a second plugin for the client does not handle calls twice', () async {
    final first = openApp()..dispose();
    final second = openApp();
    await receive(room, [callEvent(EventTypes.CallInvite, 'call')]);
    await settle();
    expect(first.screens, isEmpty);
    expect(second.screens, ['call ringing']);

    unawaited(second.voip.calls.values.single.reject());
    await settle();
    expect(sentCallEvents(), ['m.call.reject call']);
  });

  group('both people call each other', () {
    // The ids of our own calls start with a digit.
    const smaller = '!theirs';
    const larger = '~theirs';

    Future<CallSession> placeCall(
      TestVoipPlugin plugin, [
      CallType type = CallType.kVoice,
    ]) async {
      final ours = await plugin.voip.inviteToCall(room, type, userId: callPeer);
      await settle();
      expect(sentCallEvents(), ['m.call.invite ${ours.callId}']);
      return ours;
    }

    test('our call stays if its id is smaller', () async {
      final plugin = openApp();
      final ours = await placeCall(plugin);

      await receive(room, [callEvent(EventTypes.CallInvite, larger)]);
      await settle();

      expect(plugin.currentCallId, ours.callId);
      expect(ours.state, CallState.kInviteSent);
      expect(plugin.hasCall(larger), isFalse);
      // Nothing that would look like "busy" to them.
      expect(sentCallEvents(), ['m.call.invite ${ours.callId}']);

      // They give up theirs and answer ours.
      await receive(room, [
        callEvent(EventTypes.CallHangup, larger),
        callEvent(
          EventTypes.CallAnswer,
          ours.callId,
          content: {
            'answer': {'type': 'answer', 'sdp': 'v=0'},
          },
        ),
      ]);
      await settle();
      expect(ours.state, CallState.kConnecting);
      expect(callkit.count('showMissCallNotification', larger), 0);
    });

    test('we give up ours and answer theirs if its id is smaller', () async {
      final plugin = openApp();
      final ours = await placeCall(plugin);

      await receive(room, [
        callEvent(EventTypes.CallInvite, smaller),
        candidates(smaller),
      ]);
      await settle();

      expect(sentCallEvents(), [
        'm.call.invite ${ours.callId}',
        'm.call.hangup ${ours.callId}',
        'm.call.answer $smaller',
      ]);
      final hangup = FakeMatrixApi.calledEndpoints.entries
          .firstWhere((e) => e.key.contains('/send/m.call.hangup/'))
          .value
          .single;
      // The call history skips it.
      expect('$hangup', contains(CallHistoryService.replacedReason));
      expect(plugin.currentCallId, smaller);
      expect(plugin.voip.calls.values.single.state, CallState.kConnecting);
      expect(plugin.screens, [
        '${ours.callId} kCreateOffer',
        '$smaller ringing',
      ]);
      expect(plugin.connection.candidates, isNotEmpty);
    });

    test('also in the background, without callkit', () async {
      final plugin = openApp();
      await placeCall(plugin);
      setLifecycle(AppLifecycleState.paused);

      final invite = callEvent(EventTypes.CallInvite, smaller);
      await receive(room, [invite]);
      await BackgroundCallService.instance.onInvitePush(
        Event.fromMatrixEvent(invite, room),
        callerName: 'Bob',
      );
      await settle();

      expect(sentCallEvents(), contains('m.call.answer $smaller'));
      expect(callkit.count('showCallkitIncoming', smaller), 0);
      expect(await isSyncing(), isTrue);
    });

    test('their video call rings if we placed a voice call', () async {
      final plugin = openApp();
      final ours = await placeCall(plugin);

      await receive(room, [
        callEvent(
          EventTypes.CallInvite,
          smaller,
          content: {
            'offer': {
              'type': 'offer',
              'sdp': 'v=0\nm=video 9 UDP/TLS/RTP/SAVPF 96',
            },
          },
        ),
      ]);
      await settle();

      expect(sentCallEvents(), [
        'm.call.invite ${ours.callId}',
        'm.call.hangup ${ours.callId}',
      ]);
      expect(plugin.voip.calls.values.single.state, CallState.kRinging);
      expect(plugin.tones, 1);
    });

    test('a call from somebody else is still turned away', () async {
      final plugin = openApp();
      final ours = await placeCall(plugin);

      await receive(room, [
        callEvent(
          EventTypes.CallInvite,
          smaller,
          sender: '@carol:example.invalid',
        ),
      ]);
      await settle();

      expect(sentCallEvents(), [
        'm.call.invite ${ours.callId}',
        'm.call.reject $smaller',
      ]);
      expect(plugin.currentCallId, ours.callId);
    });
  });
}
