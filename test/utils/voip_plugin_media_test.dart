// ignore_for_file: depend_on_referenced_packages

import 'dart:async';

import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio_platform_interface/just_audio_platform_interface.dart';
import 'package:matrix/matrix.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/utils/voip/user_media_manager.dart';
import 'package:fluffychat/utils/voip_plugin.dart';
import 'test_client.dart';
import 'trustwork_test_helpers.dart';
import 'voip_call_harness.dart';

/// The ring tone and the TURN servers of [VoipPlugin].
void main() {
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Client client;
  late SharedPreferences store;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await AppSettings.init(loadWebConfigFile: false);
    store = await SharedPreferences.getInstance();
    client = await prepareTestClient(loggedIn: true);
    client.backgroundSync = false;
  });

  group('the ring tone', () {
    late _FakeJustAudio audio;
    late CallHarness harness;

    setUp(() {
      JustAudioPlatform.instance = audio = _FakeJustAudio();
      const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
      messenger.setMockMethodCallHandler(
        pathProvider,
        (_) async => '.dart_tool/voip_plugin_media_test',
      );
      addTearDown(() => messenger.setMockMethodCallHandler(pathProvider, null));
      harness = CallHarness(client, store);
      harness.plugin.background = false;
      addTearDown(harness.plugin.dispose);
      addTearDown(UserMediaManager().stopRingingTone);
    });

    Future<CallSession> ring(String callId) async {
      await harness.receiveInvite(callId);
      await pumpEventQueue();
      expect(audio.playing, isTrue);
      final call = harness.call(callId);
      addTearDown(
        () => call.terminate(CallParty.kLocal, CallErrorCode.userHangup, false),
      );
      return call;
    }

    for (final state in [CallState.kCreateAnswer, CallState.kEnded]) {
      test('stops on $state, also after the app was left', () async {
        final call = await ring('one');
        harness.plugin.background = true;

        await harness.plugin.stopRingtone();
        call.setCallState(state);
        await pumpEventQueue();

        expect(audio.playing, isFalse);
      });
    }

    test('goes on when the SDK stops it for another call', () async {
      await ring('one');

      await harness.voip.onCallHangup(harness.room, {'call_id': 'two'});

      expect(audio.playing, isTrue);
    });
  });

  group('the TURN servers', () {
    var password = 0;
    late Map<String, dynamic> configuration;

    setUp(() {
      const webRtc = MethodChannel('FlutterWebRTC.Method');
      messenger.setMockMethodCallHandler(webRtc, (call) async {
        if (call.method == 'createPeerConnection') {
          configuration = Map.from(call.arguments['configuration'] as Map);
        }
        return {'peerConnectionId': 'pc'};
      });
      addTearDown(() => messenger.setMockMethodCallHandler(webRtc, null));
    });

    String? credential() {
      final servers = configuration['iceServers'] as List;
      return servers.isEmpty ? null : servers.single['credential'] as String;
    }

    void answerTurn(Map<String, Object?> Function() answer) =>
        FakeMatrixApi.currentApi!.api['GET']!['/client/v3/voip/turnServer'] =
            (_) => answer();

    Map<String, Object?> fresh() => {
      'username': 'user',
      'password': 'password ${++password}',
      'uris': ['turn:turn.example.invalid?transport=udp'],
      'ttl': 60,
    };

    test(
      'are asked for again for every call, and kept as a fallback',
      () async {
        final plugin = VoipPlugin(
          TestMatrixState(client: client, store: store),
        );
        addTearDown(plugin.dispose);

        answerTurn(() => throw Exception('offline'));
        await plugin.createPeerConnection({'iceServers': const []});
        expect(credential(), isNull);

        answerTurn(fresh);
        await plugin.createPeerConnection({'iceServers': const []});
        expect(credential(), 'password 1');
        await plugin.createPeerConnection({'iceServers': const []});
        expect(credential(), 'password 2');

        answerTurn(() => throw Exception('offline'));
        await plugin.createPeerConnection({'iceServers': const []});
        expect(credential(), 'password 2');
      },
    );

    test('never hold up a call in the SDK', () async {
      final plugin = VoipPlugin(TestMatrixState(client: client, store: store));
      addTearDown(plugin.dispose);
      var asked = false;
      answerTurn(() {
        asked = true;
        return fresh();
      });

      await plugin.voip.getIceServers();

      expect(asked, isFalse);
    });
  });
}

class _FakeJustAudio extends JustAudioPlatform {
  final _players = <String, _FakePlayer>{};

  bool get playing => _players.values.any((p) => p.playing);

  @override
  Future<AudioPlayerPlatform> init(InitRequest request) async =>
      _players[request.id] = _FakePlayer(request.id);

  @override
  Future<DisposePlayerResponse> disposePlayer(
    DisposePlayerRequest request,
  ) async {
    _players.remove(request.id);
    return DisposePlayerResponse();
  }
}

class _FakePlayer extends AudioPlayerPlatform {
  _FakePlayer(super.id);

  bool playing = false;

  final _events = StreamController<PlaybackEventMessage>.broadcast();

  @override
  Stream<PlaybackEventMessage> get playbackEventMessageStream => _events.stream;

  @override
  Future<LoadResponse> load(LoadRequest request) async {
    _events.add(
      PlaybackEventMessage(
        processingState: ProcessingStateMessage.ready,
        updateTime: DateTime.now(),
        updatePosition: Duration.zero,
        bufferedPosition: Duration.zero,
        duration: const Duration(seconds: 1),
        icyMetadata: null,
        currentIndex: 0,
        androidAudioSessionId: null,
      ),
    );
    return LoadResponse(duration: const Duration(seconds: 1));
  }

  @override
  Future<PlayResponse> play(PlayRequest request) async {
    playing = true;
    return PlayResponse();
  }

  @override
  Future<PauseResponse> pause(PauseRequest request) async {
    playing = false;
    return PauseResponse();
  }

  @override
  Future<SetVolumeResponse> setVolume(SetVolumeRequest request) async =>
      SetVolumeResponse();

  @override
  Future<SetSpeedResponse> setSpeed(SetSpeedRequest request) async =>
      SetSpeedResponse();

  @override
  Future<SetPitchResponse> setPitch(SetPitchRequest request) async =>
      SetPitchResponse();

  @override
  Future<SetSkipSilenceResponse> setSkipSilence(
    SetSkipSilenceRequest request,
  ) async => SetSkipSilenceResponse();

  @override
  Future<SetLoopModeResponse> setLoopMode(SetLoopModeRequest request) async =>
      SetLoopModeResponse();

  @override
  Future<SetShuffleModeResponse> setShuffleMode(
    SetShuffleModeRequest request,
  ) async => SetShuffleModeResponse();
}
