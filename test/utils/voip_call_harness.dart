import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix/matrix.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webrtc_interface/webrtc_interface.dart';

import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/voip/background_call_service.dart';
import 'package:fluffychat/utils/voip/call_event_buffer.dart';
import 'package:fluffychat/utils/voip_plugin.dart';
import 'package:fluffychat/widgets/fluffy_chat_app.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/trustwork/call_button.dart';
import 'trustwork_test_helpers.dart';

const callPeer = '@bob:example.invalid';

/// Calls without a phone: the app's [VoipPlugin] and the SDK's [VoIP] are the
/// real ones, only WebRTC and the room's `sendEvent` are fake.
class CallHarness {
  CallHarness(Client client, SharedPreferences store)
    : matrix = _CallMatrixState(client: client, store: store),
      room = CallTestRoom(client) {
    // The tests share the client and reuse call ids, and a call that is over
    // never rings again.
    CallEventBuffer.release(client);
    // Its futures would belong to the fake clock of an earlier test.
    BackgroundCallService.reset();
    plugin = TestVoipPlugin(matrix)
      // No ring tone: loading it takes real time, which widget tests don't
      // have.
      ..background = true;
    matrix.voipPlugin = plugin;
  }

  final MatrixState matrix;
  final CallTestRoom room;
  late final TestVoipPlugin plugin;

  VoIP get voip => plugin.voip;

  CallSession call(String callId) =>
      voip.calls.entries.firstWhere((e) => e.key.callId == callId).value;

  /// What the SDK does with an `m.call.invite` from [callPeer].
  Future<void> receiveInvite(String callId) =>
      voip.onCallInvite(room, callPeer, 'BOBDEVICE', {
        'call_id': callId,
        'party_id': 'BOBDEVICE',
        'version': '1',
        'lifetime': 60000,
        'offer': {'type': 'offer', 'sdp': 'v=0'},
      });

  /// Places a call up to where the SDK would send the invite.
  Future<CallSession> placeCall([CallType type = CallType.kVoice]) =>
      voip.inviteToCall(room, type, userId: callPeer);

  static Finder get acceptButton => find.byWidgetPredicate(
    (w) => w is CallButton && w.kind == CallButtonKind.accept,
  );

  static Finder get refuseButton => find.byWidgetPredicate(
    (w) => w is CallButton && w.kind == CallButtonKind.refuse,
  );

  /// Ends what still runs, and the screens and timers that come with it.
  Future<void> dispose(WidgetTester tester) async {
    for (final call in voip.calls.values.toList()) {
      await call.terminate(CallParty.kLocal, CallErrorCode.userHangup, false);
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
    plugin.dispose();
  }

  /// The app around [router], with the app's own root navigator key: that is
  /// where the plugin shows calls.
  Widget app(GoRouter router) => Builder(
    builder: (context) => MaterialApp.router(
      theme: FluffyThemes.buildTheme(context, Brightness.dark),
      localizationsDelegates: L10n.localizationsDelegates,
      supportedLocales: L10n.supportedLocales,
      routerConfig: router,
      builder: (context, child) =>
          Provider<MatrixState>.value(value: matrix, child: child!),
    ),
  );

  static GlobalKey<NavigatorState> get navigatorKey =>
      FluffyChatApp.router.routerDelegate.navigatorKey;

  /// Answers flutter_webrtc's renderer and audio route calls. Returns the
  /// log of the calls as `method arguments`.
  static List<String> mockWebRtcChannel({
    List<String> audioOutputs = const [],
  }) {
    final log = <String>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const channel = MethodChannel('FlutterWebRTC.Method');
    messenger.setMockMethodCallHandler(channel, (call) async {
      log.add('${call.method} ${call.arguments}');
      return switch (call.method) {
        'createVideoRenderer' => {'textureId': 1},
        'getSources' => {
          'sources': [
            for (final output in audioOutputs)
              {
                'deviceId': output,
                'groupId': output,
                'label': output,
                'kind': 'audiooutput',
              },
          ],
        },
        _ => null,
      };
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    const events = MethodChannel('FlutterWebRTC/Texture1');
    messenger.setMockMethodCallHandler(events, (_) async => null);
    addTearDown(() => messenger.setMockMethodCallHandler(events, null));
    return log;
  }
}

class _CallMatrixState extends TestMatrixState {
  _CallMatrixState({super.client, super.store});

  @override
  BuildContext get context => CallHarness.navigatorKey.currentContext!;
}

class CallTestRoom extends Room {
  CallTestRoom(Client client)
    : super(id: '!call:example.invalid', client: client);

  /// What the app itself sent here. The SDK's call events don't go through
  /// [sendEvent].
  final sent = <({String type, Map<String, dynamic> content})>[];

  /// Null in the room of a contact request that isn't accepted yet.
  @override
  String? directChatMatrixID = callPeer;

  /// Without the lookup in the database, which takes real time.
  @override
  User unsafeGetUserFromMemoryOrFallback(String mxID) => User(mxID, room: this);

  @override
  Future<String?> sendEvent(
    Map<String, dynamic> content, {
    String type = EventTypes.Message,
    String? txid,
    Event? inReplyTo,
    String? editEventId,
    String? threadRootEventId,
    String? threadLastEventId,
    bool displayPendingEvent = true,
  }) async {
    sent.add((type: type, content: content));
    return 'event';
  }
}

class TestVoipPlugin extends VoipPlugin {
  TestVoipPlugin(super.matrix);

  /// Answers getUserMedia, e.g. with a future that waits for the permission
  /// dialog. Grants the microphone at once by default.
  Future<MediaStream> Function() microphone = () async => FakeMediaStream();

  @override
  MediaDevices get mediaDevices => _FakeMediaDevices(microphone);

  @override
  Future<RTCPeerConnection> createPeerConnection(
    Map<String, dynamic> configuration, [
    Map<String, dynamic> constraints = const {},
  ]) async => _FakePeerConnection();
}

class _FakeMediaDevices extends Fake implements MediaDevices {
  _FakeMediaDevices(this.microphone);

  final Future<MediaStream> Function() microphone;

  @override
  Function(dynamic event)? ondevicechange;

  @override
  Future<MediaStream> getUserMedia(Map<String, dynamic> constraints) =>
      microphone();
}

class FakeMediaStream extends Fake implements MediaStream {
  bool disposed = false;

  @override
  String get id => 'stream';

  @override
  String get ownerTag => 'local';

  @override
  List<MediaStreamTrack> getTracks() => const [];

  @override
  List<MediaStreamTrack> getAudioTracks() => const [];

  @override
  List<MediaStreamTrack> getVideoTracks() => const [];

  @override
  Future<void> dispose() async => disposed = true;
}

class _FakePeerConnection implements RTCPeerConnection {
  @override
  Future<RTCSessionDescription> createOffer([
    Map<String, dynamic>? constraints,
  ]) async => RTCSessionDescription('v=0', 'offer');

  @override
  Future<RTCSessionDescription> createAnswer([
    Map<String, dynamic>? constraints,
  ]) async => RTCSessionDescription('v=0', 'answer');

  // Callback setters and methods without a result.
  @override
  Object? noSuchMethod(Invocation invocation) =>
      invocation.isMethod ? Future<void>.value() : null;
}
