import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/pages/my_info/view_model/my_info_view_model.dart';
import 'package:fluffychat/utils/call_history/call_history_service.dart';
import '../../utils/test_client.dart';

void main() {
  late Client client;

  setUpAll(() async {
    client = await prepareTestClient(loggedIn: true);
  });

  final base = DateTime(2025, 8, 20, 12);

  Room roomWith(String id, String type, DateTime at) {
    final room = Room(id: id, client: client);
    room.lastEvent = Event(
      content: <String, dynamic>{'msgtype': 'm.text', 'body': 'hi'},
      type: type,
      eventId: '\$$id',
      senderId: '@bob:server',
      originServerTs: at,
      room: room,
    );
    return room;
  }

  CallHistoryEntry call(
    String roomId,
    DateTime at,
    CallHistoryDirection direction,
    CallOutcome outcome,
  ) => CallHistoryEntry(
    roomId: roomId,
    peerMxid: '@bob:server',
    callId: '$roomId-${at.millisecondsSinceEpoch}',
    startedAt: at,
    direction: direction,
    outcome: outcome,
  );

  test('merges messages and calls newest first, capped at 5', () {
    final rooms = [
      roomWith('!a:s', EventTypes.Message, base),
      roomWith('!b:s', EventTypes.Message, base.add(const Duration(hours: 3))),
      // A call event as lastEvent is covered by the call history.
      roomWith(
        '!c:s',
        EventTypes.CallHangup,
        base.add(const Duration(hours: 9)),
      ),
    ];
    final calls = [
      call(
        '!c:s',
        base.add(const Duration(hours: 1)),
        CallHistoryDirection.incoming,
        CallOutcome.missed,
      ),
      call(
        '!c:s',
        base.add(const Duration(hours: 2)),
        CallHistoryDirection.outgoing,
        CallOutcome.answered,
      ),
      call(
        '!c:s',
        base.add(const Duration(hours: 4)),
        CallHistoryDirection.incoming,
        CallOutcome.declined,
      ),
      call(
        '!c:s',
        base.subtract(const Duration(hours: 1)),
        CallHistoryDirection.incoming,
        CallOutcome.answered,
      ),
    ];

    final recents = MyInfoViewModel.mergeRecents(rooms: rooms, calls: calls);

    expect(recents.map((r) => r.actionType), [
      RecentActionType.incomingCall,
      RecentActionType.groupChat,
      RecentActionType.outgoingCall,
      RecentActionType.missedCall,
      RecentActionType.groupChat,
    ]);
    expect(recents.map((r) => r.roomId), [
      '!c:s',
      '!b:s',
      '!c:s',
      '!c:s',
      '!a:s',
    ]);
    expect(recents[1].event, isNotNull);
    expect(recents.first.call, isNotNull);
  });

  test('skips rooms that are not joined or have no last event', () {
    final left = roomWith('!left:s', EventTypes.Message, base)
      ..membership = Membership.leave;
    final empty = Room(id: '!empty:s', client: client);
    final recents = MyInfoViewModel.mergeRecents(
      rooms: [left, empty],
      calls: const [],
    );
    expect(recents, isEmpty);
  });

  test('fixed view model keeps its state', () async {
    final vm = MyInfoViewModel.fixed(
      const MyInfoState(
        mxid: '@u1:s',
        displayName: 'Jméno Příjmení',
        loading: false,
      ),
      client: client,
      callHistory: CallHistoryService(client),
    );
    await vm.loadProfile();
    expect(vm.value.displayName, 'Jméno Příjmení');
    vm.dispose();
  });
}
