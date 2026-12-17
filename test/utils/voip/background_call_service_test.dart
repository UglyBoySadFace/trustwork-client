import 'dart:convert';

import 'package:flutter/widgets.dart';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/utils/push_helper.dart';
import 'package:fluffychat/utils/voip/background_call_service.dart';
import 'package:fluffychat/utils/voip/call_event_buffer.dart';
import 'call_test_helpers.dart';

class FakeInAppCalls implements InAppCalls {
  @override
  String? currentCallId;

  /// Whether the in-app call screen is up for [currentCallId].
  bool screenVisible = false;

  @override
  bool hasCall(String callId) => callId == currentCallId;

  @override
  bool shouldRingOutside(String callId) =>
      currentCallId == null || (hasCall(callId) && !screenVisible);

  @override
  void onCallkitAccept(String callId) {}

  @override
  void onCallkitDecline(String callId) {}

  @override
  void onCallkitHangup(String callId) {}
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late Client client;
  late Room room;
  late FakeCallkit callkit;

  void setLifecycle(AppLifecycleState state) {
    binding.handleAppLifecycleStateChanged(state);
  }

  Future<void> push(MatrixEvent event) => pushHelper(
    PushNotification(devices: [], eventId: event.eventId, roomId: room.id),
    client: client,
    flutterLocalNotificationsPlugin: FlutterLocalNotificationsPlugin(),
  );

  /// What pushHelper does for an invite on a phone.
  Future<void> pushInvite(MatrixEvent invite) async =>
      BackgroundCallService.instance.onInvitePush(
        Event.fromMatrixEvent(invite, room),
        callerName: 'Bob',
        receivedBefore:
            await client.database.getEventById(invite.eventId, room) != null,
      );

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 200));

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppSettings.init(loadWebConfigFile: false);
    BackgroundCallService.reset(supported: true);
    callkit = FakeCallkit();
    (client, room) = await prepareCallClient();
    FakeMatrixApi.calledEndpoints.clear();
  });

  tearDown(() async {
    BackgroundCallService.reset();
    await client.dispose();
  });

  group('sync loop', () {
    test('runs in the background only during a call', () {
      for (final state in AppLifecycleState.values) {
        expect(
          syncWanted(state, callActive: false),
          state == AppLifecycleState.resumed,
          reason: '$state',
        );
        expect(syncWanted(state, callActive: true), isTrue);
      }
    });

    test('a hangup push does not stop it while the app is open', () async {
      setLifecycle(AppLifecycleState.resumed);
      client.backgroundSync = true;
      final hangup = callEvent(EventTypes.CallHangup, 'call');
      await receive(room, [hangup]);

      await push(hangup);

      expect(await isSyncing(), isTrue);
    });

    test('stops when the last call ends in the background', () async {
      final calls = FakeInAppCalls()..currentCallId = 'call';
      final service = BackgroundCallService.instance..attach(client, calls);
      setLifecycle(AppLifecycleState.paused);
      service.refreshSync();
      expect(await isSyncing(), isTrue);

      calls.currentCallId = null;
      service.refreshSync();
      expect(await isSyncing(), isFalse);
    });
  });

  // The app was killed and a push started it: there is no GUI, so main()
  // starts the service alone.
  group('without a GUI', () {
    setUp(() async {
      setLifecycle(AppLifecycleState.detached);
      client.backgroundSync = false;
      BackgroundCallService.instance.start(client);
      await settle();
    });

    Future<MatrixEvent> ring(
      String callId, {
      Duration age = Duration.zero,
      bool synced = false,
      Map<String, Object?> content = const {},
    }) async {
      final invite = callEvent(
        EventTypes.CallInvite,
        callId,
        age: age,
        content: content,
      );
      if (synced) await receive(room, [invite]);
      await pushInvite(invite);
      return invite;
    }

    test('rings with what is left of the invite', () async {
      await ring('call', age: const Duration(seconds: 20));
      expect(callkit.ringing, ['call']);
      expect(callkit.shown!['duration'], inInclusiveRange(39000, 40000));
      expect(callkit.shown!['type'], 0);
    });

    test('speaks the language of the phone, else English', () async {
      addTearDown(binding.platformDispatcher.clearLocaleTestValue);
      binding.platformDispatcher.localeTestValue = const Locale('cs');
      await ring('czech');
      expect(callkit.shown!['textDecline'], 'Odmítnout');
      binding.platformDispatcher.localeTestValue = const Locale('xx');
      await ring('unknown');
      expect(callkit.shown!['textDecline'], 'Decline');
    });

    test('announces a video call as such', () async {
      await ring(
        'call',
        content: {
          'offer': {'type': 'offer', 'sdp': 'v=0\r\nm=video 9 UDP/TLS/RTP/SAVPF'},
        },
      );
      expect(callkit.shown!['type'], 1);
    });

    test('stops ringing when the caller gives up', () async {
      await ring('call');
      await receive(room, [callEvent(EventTypes.CallInvite, 'call')]);
      await receive(room, [callEvent(EventTypes.CallHangup, 'call')]);
      await settle();
      expect(callkit.ringing, isEmpty);
      expect(callkit.count('showMissCallNotification', 'call'), 1);
      // Callkit reported "declined", but the user did not decline.
      expect(sentCallEvents(), isEmpty);
      expect(
        await BackgroundCallService.instance.decisionFor('call'),
        CallkitDecision.none,
      );
    });

    test('stops ringing when another device answers', () async {
      await ring('call');
      await receive(room, [
        callEvent(EventTypes.CallAnswer, 'call', sender: client.userID!),
      ]);
      await settle();
      expect(callkit.ringing, isEmpty);
      expect(callkit.count('showMissCallNotification', 'call'), 0);
    });

    test('syncs while it rings, not longer', () async {
      await ring('call');
      expect(BackgroundCallService.instance.needsSync(client), isTrue);
      expect(await isSyncing(), isTrue);
      await callkit.timeOut('call');
      expect(BackgroundCallService.instance.needsSync(client), isFalse);
      expect(await isSyncing(), isFalse);
    });

    for (final synced in [true, false]) {
      test('tells the caller about a decline (synced: $synced)', () async {
        await ring('call', synced: synced);
        await callkit.decline('call');
        await settle();
        expect(sentCallEvents(), ['m.call.reject call']);
        // What the caller's SDK checks.
        final reject = FakeMatrixApi.calledEndpoints.entries
            .firstWhere((e) => e.key.contains('/send/m.call.reject/'))
            .value
            .single;
        expect(jsonDecode(reject as String), {
          'call_id': 'call',
          'party_id': client.deviceID,
          'version': '1',
        });
      });
    }

    test('does not ring for a call that is over', () async {
      final invite = callEvent(EventTypes.CallInvite, 'call');
      await receive(room, [invite, callEvent(EventTypes.CallHangup, 'call')]);
      await pushInvite(invite);
      expect(callkit.count('showCallkitIncoming', 'call'), 0);
      expect(callkit.count('showMissCallNotification', 'call'), 1);
    });

    test('does not ring for a call that ended before this process', () async {
      final invite = callEvent(EventTypes.CallInvite, 'call');
      await receive(room, [
        invite,
        callEvent(EventTypes.CallAnswer, 'call', sender: client.userID!),
        callEvent(EventTypes.CallHangup, 'call'),
      ]);
      CallEventBuffer.release(client);
      await pushInvite(invite);
      expect(callkit.log, isEmpty);
    });

    test('tells about an expired call instead of ringing', () async {
      await ring('call', age: const Duration(minutes: 5));
      expect(callkit.count('showCallkitIncoming', 'call'), 0);
      expect(callkit.count('showMissCallNotification', 'call'), 1);
    });

    test('rings once for a repeated push', () async {
      final invite = await ring('call');
      await pushInvite(invite);
      expect(callkit.count('showCallkitIncoming', 'call'), 1);
    });
  });

  group('after a restart', () {
    Map<Object?, Object?> entry(
      String callId, {
      required bool accepted,
      required Duration expiresIn,
    }) => {
      'id': callId,
      'isAccepted': accepted,
      'extra': {
        'expires_at': DateTime.now().add(expiresIn).millisecondsSinceEpoch,
      },
    };

    test('knows accepted calls by id, and drops stale ones', () async {
      callkit.active
        ..['stale'] = entry(
          'stale',
          accepted: true,
          expiresIn: const Duration(hours: -1),
        )
        ..['accepted'] = entry(
          'accepted',
          accepted: true,
          expiresIn: const Duration(seconds: 30),
        )
        ..['ringing'] = entry(
          'ringing',
          accepted: false,
          expiresIn: const Duration(seconds: 30),
        );
      final service = BackgroundCallService.instance..start(client);
      expect(await service.decisionFor('stale'), CallkitDecision.none);
      expect(await service.decisionFor('accepted'), CallkitDecision.accepted);
      expect(await service.decisionFor('ringing'), CallkitDecision.none);
      expect(await service.decisionFor('other'), CallkitDecision.none);
      expect(callkit.active.keys, ['accepted', 'ringing']);
    });

    test('gives up an accepted call that never arrives', () async {
      callkit.active['accepted'] = entry(
        'accepted',
        accepted: true,
        // The service waits 5 seconds longer.
        expiresIn: const Duration(milliseconds: 100),
      );
      final service = BackgroundCallService.instance..start(client);
      expect(await service.decisionFor('accepted'), CallkitDecision.accepted);
      await Future<void>.delayed(const Duration(seconds: 6));
      expect(await service.decisionFor('accepted'), CallkitDecision.none);
      expect(callkit.active, isEmpty);
    });
  });

  group('with the app open', () {
    late FakeInAppCalls calls;

    setUp(() async {
      calls = FakeInAppCalls();
      BackgroundCallService.instance.attach(client, calls);
      await settle();
    });

    test('does not ring over the in-app screen when inactive', () async {
      setLifecycle(AppLifecycleState.inactive);
      calls
        ..currentCallId = 'call'
        ..screenVisible = true;
      await pushInvite(callEvent(EventTypes.CallInvite, 'call'));
      expect(callkit.log, isEmpty);
    });

    test('the in-app screen silences callkit without declining', () async {
      setLifecycle(AppLifecycleState.inactive);
      await pushInvite(callEvent(EventTypes.CallInvite, 'call'));
      expect(callkit.ringing, ['call']);
      expect(BackgroundCallService.instance.silenceCallkit('call'), isTrue);
      await settle();
      expect(callkit.count('hideCallkitIncoming', 'call'), 1);
      expect(sentCallEvents(), isEmpty);
      expect(BackgroundCallService.instance.silenceCallkit('call'), isFalse);
    });

    test('shows a missed call once, and not over the open app', () async {
      final service = BackgroundCallService.instance;
      Future<void> miss() => service.showMissedCall(
        'call',
        callerName: 'Bob',
        isVideo: false,
      );
      setLifecycle(AppLifecycleState.resumed);
      await miss();
      expect(callkit.log, isEmpty);
      setLifecycle(AppLifecycleState.paused);
      await miss();
      await miss();
      expect(callkit.count('showMissCallNotification', 'call'), 1);
      expect(callkit.shown!['nameCaller'], 'Bob');
    });

    test('a logout ends the ringing', () async {
      setLifecycle(AppLifecycleState.paused);
      await pushInvite(callEvent(EventTypes.CallInvite, 'call'));
      BackgroundCallService.instance.stop(client);
      await settle();
      expect(callkit.ringing, isEmpty);
      expect(sentCallEvents(), isEmpty);
    });
  });
}
