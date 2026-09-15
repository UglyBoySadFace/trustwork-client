import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/pages/calls/view_model/calls_view_model.dart';
import 'package:fluffychat/utils/call_history/call_history_service.dart';
import '../../utils/test_client.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Client client;
  late String me;
  const peer = '@bob:server';
  var counter = 0;
  final t0 = DateTime(2026, 8, 20, 14);

  setUpAll(() async {
    client = await prepareTestClient(loggedIn: true);
    me = client.userID!;
  });

  Room newRoom() => Room(id: '!vm${counter++}:server', client: client);

  Event invite(Room room, String sender, int minutes) => Event(
    content: <String, dynamic>{'call_id': 'c${counter++}', 'version': '1'},
    type: EventTypes.CallInvite,
    eventId: '\$vm${counter++}',
    senderId: sender,
    originServerTs: t0.add(Duration(minutes: minutes)),
    room: room,
  );

  Future<CallsLastSeenStore> store([Map<String, Object> values = const {}]) {
    SharedPreferences.setMockInitialValues(values);
    return SharedPreferences.getInstance().then(CallsLastSeenStore.new);
  }

  test('rows: one per room, latest call first', () async {
    final service = CallHistoryService(client);
    final a = newRoom();
    final b = newRoom();
    final c = newRoom();
    service.debugSeed(a, [invite(a, peer, 0), invite(a, me, 50)]);
    service.debugSeed(b, [invite(b, peer, 90)]);
    service.debugSeed(c, [invite(c, me, 10)]);

    final vm = CallsViewModel(service, await store());
    await pumpEventQueue();

    expect(vm.value.loading, isFalse);
    expect(vm.value.rows.map((r) => r.roomId), [b.id, a.id, c.id]);
    expect(
      vm.value.rows[1].latest.startedAt,
      t0.add(const Duration(minutes: 50)),
    );
    vm.dispose();
    await service.dispose();
  });

  test('missed counts respect lastSeen, tab open and openRoom', () async {
    final service = CallHistoryService(client);
    final a = newRoom();
    final b = newRoom();
    service.debugSeed(a, [invite(a, peer, 0), invite(a, peer, 30)]);
    service.debugSeed(b, [invite(b, peer, 5)]);

    final lastSeen = await store({
      CallsLastSeenStore.keyFor(a.id): t0
          .add(const Duration(minutes: 10))
          .millisecondsSinceEpoch,
    });
    final vm = CallsViewModel(service, lastSeen);
    await pumpEventQueue();

    int missed(Room room) =>
        vm.value.rows.firstWhere((r) => r.roomId == room.id).missedCount;
    expect(missed(a), 1);
    expect(missed(b), 1);

    // Opening the tab marked both rooms seen for the next visit.
    expect(lastSeen.lastSeen(a.id)!.isAfter(t0), isTrue);
    expect(lastSeen.lastSeen(b.id), isNotNull);

    vm.openRoom(a.id);
    expect(missed(a), 0);
    expect(missed(b), 1);
    vm.dispose();

    final reopened = CallsViewModel(service, lastSeen);
    await pumpEventQueue();
    expect(reopened.value.rows.every((r) => r.missedCount == 0), isTrue);
    reopened.dispose();
    await service.dispose();
  });
}
