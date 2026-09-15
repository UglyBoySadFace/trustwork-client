import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/contact_request_room_title.dart';
import 'package:fluffychat/utils/contacts/contacts_cache.dart';
import 'test_client.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Client client;
  var counter = 0;

  setUpAll(() async {
    client = await prepareTestClient(loggedIn: true);
  });

  setUp(ContactRequestEventIndex.reset);

  Future<ContactsCache> cacheWith(Map<String, String> contacts) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      ContactsCache.storageKey: jsonEncode(contacts),
    });
    return ContactsCache()
      ..loadFromStore(await SharedPreferences.getInstance());
  }

  Event request(Room room, {String sender = '@bob:server', int day = 20}) =>
      Event(
        content: <String, dynamic>{'request_id': 7},
        type: contactRequestEventType,
        eventId: '\$cr${counter++}',
        senderId: sender,
        originServerTs: DateTime(2026, 8, day),
        room: room,
      );

  Event callInvite(Room room, {int day = 21}) => Event(
    content: <String, dynamic>{
      'call_id': 'call1',
      'version': '1',
      'lifetime': 60000,
      'offer': {'type': 'offer', 'sdp': 'v=0'},
    },
    type: EventTypes.CallInvite,
    eventId: '\$call${counter++}',
    senderId: '@bob:server',
    originServerTs: DateTime(2026, 8, day),
    room: room,
  );

  Room newRoom() => Room(id: '!r${counter++}:server', client: client);

  test('request followed by m.call.invite stays pending incoming', () async {
    final cache = await cacheWith({});
    final room = newRoom();
    final cr = request(room);
    ContactRequestEventIndex.record(cr);
    room.lastEvent = callInvite(room);

    expect(pendingIncomingContactRequest(room, cache), same(cr));
    // Title follows the same detection (no requester name → the mxid).
    expect(contactRequestRoomTitle(room, cache, _NoL10n()), '@bob:server');
  });

  test('call room without a known request is not pending', () async {
    final cache = await cacheWith({});
    final room = newRoom()..lastEvent = null;
    room.lastEvent = callInvite(room);
    expect(pendingIncomingContactRequest(room, cache), isNull);
  });

  test('a message after the request is not hidden behind it', () async {
    final cache = await cacheWith({});
    final room = newRoom();
    ContactRequestEventIndex.record(request(room));
    room.lastEvent = Event(
      content: <String, dynamic>{'msgtype': 'm.text', 'body': 'hi'},
      type: EventTypes.Message,
      eventId: '\$msg${counter++}',
      senderId: '@bob:server',
      originServerTs: DateTime(2026, 8, 22),
      room: room,
    );
    expect(pendingIncomingContactRequest(room, cache), isNull);
  });

  test(
    'requester already a contact, or my own request, is not pending',
    () async {
      final room = newRoom();
      ContactRequestEventIndex.record(request(room));
      room.lastEvent = callInvite(room);
      expect(
        pendingIncomingContactRequest(
          room,
          await cacheWith({'@bob:server': 'Bob'}),
        ),
        isNull,
      );

      final mine = newRoom();
      ContactRequestEventIndex.record(request(mine, sender: client.userID!));
      mine.lastEvent = callInvite(mine);
      final cache = await cacheWith({});
      expect(pendingIncomingContactRequest(mine, cache), isNull);
      expect(
        contactRequestRoomTitle(mine, cache, _NoL10n()),
        'Pending request',
      );
    },
  );

  test('record keeps the newest request', () {
    final room = newRoom();
    final newer = request(room, day: 22);
    ContactRequestEventIndex.record(newer);
    ContactRequestEventIndex.record(request(room, day: 20));
    expect(ContactRequestEventIndex.latestFor(room.id), same(newer));
  });

  test('pinPendingContactRequests moves pending rooms up, stable', () async {
    final cache = await cacheWith({});
    final a = newRoom();
    final pending1 = newRoom()..lastEvent = null;
    pending1.lastEvent = request(pending1);
    final b = newRoom();
    final pending2 = newRoom();
    ContactRequestEventIndex.record(request(pending2));
    pending2.lastEvent = callInvite(pending2);
    expect(pinPendingContactRequests([a, pending1, b, pending2], cache), [
      pending1,
      pending2,
      a,
      b,
    ]);
  });

  test('scan finds a stored request behind a call invite', () async {
    const roomId = '!scan:server';
    MatrixEvent timelineEvent(
      String type,
      Map<String, Object?> content,
      int i,
    ) => MatrixEvent(
      type: type,
      content: content,
      senderId: '@stranger:server',
      eventId: '\$scan$i',
      originServerTs: DateTime(2026, 8, 20, 10, i),
    );
    await client.handleSync(
      SyncUpdate(
        nextBatch: 'scan',
        rooms: RoomsUpdate(
          join: {
            roomId: JoinedRoomUpdate(
              timeline: TimelineUpdate(
                events: [
                  timelineEvent(contactRequestEventType, {'request_id': 9}, 1),
                  timelineEvent(EventTypes.CallInvite, {
                    'call_id': 'scan-call',
                    'version': '1',
                    'lifetime': 60000,
                    'offer': {'type': 'offer', 'sdp': 'v=0'},
                  }, 2),
                ],
              ),
            ),
          },
        ),
      ),
    );
    final room = client.getRoomById(roomId)!;
    final cache = await cacheWith({});
    expect(room.lastEvent?.type, EventTypes.CallInvite);
    expect(pendingIncomingContactRequest(room, cache), isNull);

    await ContactRequestEventIndex.scan(room);
    final pending = pendingIncomingContactRequest(room, cache);
    expect(pending?.content['request_id'], 9);
    expect(pending?.senderId, '@stranger:server');
  });
}

class _NoL10n implements L10n {
  @override
  dynamic noSuchMethod(Invocation invocation) => '';
}
