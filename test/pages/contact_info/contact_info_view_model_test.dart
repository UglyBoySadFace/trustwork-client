import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/pages/contact_info/view_model/contact_info_view_model.dart';
import 'package:fluffychat/pages/my_info/view_model/my_info_view_model.dart';
import 'package:fluffychat/utils/call_history/call_history_service.dart';
import '../../utils/test_client.dart';

void main() {
  late Client client;
  const contact = '@bob:server';

  setUpAll(() async {
    client = await prepareTestClient(loggedIn: true);
  });

  Room room(
    String id, {
    List<String> members = const [],
    required DateTime at,
    String type = EventTypes.Message,
  }) {
    final r = Room(id: id, client: client, membership: Membership.join);
    for (final m in members) {
      r.setState(
        Event(
          content: <String, dynamic>{'membership': 'join'},
          type: EventTypes.RoomMember,
          stateKey: m,
          eventId: '\$m$id$m',
          senderId: m,
          originServerTs: at,
          room: r,
        ),
      );
    }
    r.lastEvent = Event(
      content: <String, dynamic>{'msgtype': 'm.text', 'body': 'hi'},
      type: type,
      eventId: '\$last$id',
      senderId: contact,
      originServerTs: at,
      room: r,
    );
    return r;
  }

  CallHistoryEntry call(String roomId, String peer, DateTime at) =>
      CallHistoryEntry(
        roomId: roomId,
        peerMxid: peer,
        callId: '$roomId$at',
        startedAt: at,
        direction: CallHistoryDirection.incoming,
        outcome: CallOutcome.missed,
      );

  test('only rooms and calls shared with the contact, newest first', () {
    final previous = client.accountData['m.direct'];
    client.accountData['m.direct'] = BasicEvent(
      type: 'm.direct',
      content: {
        contact: ['!dm:s'],
        '@carol:server': ['!other:s'],
      },
    );
    addTearDown(() {
      if (previous == null) {
        client.accountData.remove('m.direct');
      } else {
        client.accountData['m.direct'] = previous;
      }
    });
    final t = DateTime(2025, 8, 20, 12);
    final rooms = [
      room('!dm:s', at: t),
      room('!other:s', at: t.add(const Duration(hours: 5))),
      room(
        '!group:s',
        members: [contact, '@carol:server'],
        at: t.add(const Duration(hours: 1)),
      ),
      room(
        '!foreign:s',
        members: ['@carol:server'],
        at: t.add(const Duration(hours: 6)),
      ),
      // A DM whose last event is a call: covered by the call history.
      room('!calldm:s', at: t, type: EventTypes.CallInvite),
    ];

    final recents = ContactInfoViewModel.contactRecents(
      rooms: rooms,
      calls: [
        call('!dm:s', contact, t.add(const Duration(hours: 2))),
        call('!other:s', '@carol:server', t.add(const Duration(hours: 3))),
      ],
      contactMxid: contact,
      directRoomId: '!dm:s',
    );

    expect(recents.map((r) => (r.roomId, r.actionType)), [
      ('!dm:s', RecentActionType.missedCall),
      ('!group:s', RecentActionType.groupChat),
      ('!dm:s', RecentActionType.directMessage),
    ]);
  });
}
