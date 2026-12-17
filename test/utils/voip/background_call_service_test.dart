import 'package:flutter/widgets.dart';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/utils/push_helper.dart';
import 'package:fluffychat/utils/voip/background_call_service.dart';
import 'call_test_helpers.dart';

class FakeInAppCalls implements InAppCalls {
  @override
  String? currentCallId;
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late Client client;
  late Room room;

  void setLifecycle(AppLifecycleState state) {
    binding.handleAppLifecycleStateChanged(state);
  }

  Future<void> push(MatrixEvent event) => pushHelper(
    PushNotification(devices: [], eventId: event.eventId, roomId: room.id),
    client: client,
    flutterLocalNotificationsPlugin: FlutterLocalNotificationsPlugin(),
  );

  /// Whether the sync loop runs, seen from the requests to the server.
  Future<bool> isSyncing() async {
    // One more request may come after the SDK's retry delay of 3 seconds.
    await Future<void>.delayed(const Duration(seconds: 4));
    FakeMatrixApi.calledEndpoints.clear();
    await Future<void>.delayed(const Duration(seconds: 1));
    return FakeMatrixApi.calledEndpoints.keys.any((e) => e.contains('/sync'));
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppSettings.init(loadWebConfigFile: false);
    BackgroundCallService.reset(supported: true);
    (client, room) = await prepareCallClient();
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
}
