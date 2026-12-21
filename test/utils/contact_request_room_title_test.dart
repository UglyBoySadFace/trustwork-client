import 'dart:convert';
import 'dart:ui';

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

  group('request sent on behalf of a business', () {
    late L10n l10n;

    setUp(() async => l10n = await lookupL10n(const Locale('en')));

    Event businessRequest(Room room) => Event(
      content: <String, dynamic>{
        'request_id': 7,
        'requester_display_name': 'Ada Admin',
        'business': {
          'id': 3,
          'name': 'Acme',
          'description': 'We fix bikes',
          'logo_url': null,
        },
      },
      type: contactRequestEventType,
      eventId: '\$cr${counter++}',
      senderId: '@bob:server',
      originServerTs: DateTime(2026, 8, 20),
      room: room,
    );

    test('pending: the company is named in the title and on the row', () async {
      final cache = await cacheWith({});
      final room = newRoom();
      room.lastEvent = businessRequest(room);

      expect(contactRequestRoomTitle(room, cache, l10n), 'Ada Admin (Acme)');
      expect(roomBusiness(room, cache)?.name, 'Acme');
    });

    test('a personal request names no company', () async {
      final cache = await cacheWith({});
      final room = newRoom();
      room.lastEvent = request(room);

      expect(roomBusiness(room, cache), isNull);
    });

    test('once accepted, the contacts cache decides, not the card', () async {
      // Accepted as an ordinary contact (e.g. the sender has since left the
      // company): the old card must not keep labelling them as Acme.
      final cache = await cacheWith({'@bob:server': 'Ada Admin'});
      final room = newRoom();
      room.lastEvent = businessRequest(room);

      expect(roomBusiness(room, cache), isNull);
      expect(contactRequestRoomTitle(room, cache, l10n), 'Ada Admin');
    });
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

  group('canSendInRoom (gate P1)', () {
    Event message(Room room, {String sender = '@bob:server'}) => Event(
      content: <String, dynamic>{'msgtype': 'm.text', 'body': 'hi'},
      type: EventTypes.Message,
      eventId: '\$msg${counter++}',
      senderId: sender,
      originServerTs: DateTime(2026, 8, 22),
      room: room,
    );

    void lockPowerLevels(Room room) => room.setState(
      Event(
        content: <String, dynamic>{
          'users': <String, int>{},
          'users_default': 0,
          'events_default': 50,
          'events': <String, int>{
            EventTypes.Message: 50,
            EventTypes.Encrypted: 50,
          },
        },
        type: EventTypes.RoomPowerLevels,
        eventId: '\$pl${counter++}',
        senderId: '@bob:server',
        stateKey: '',
        originServerTs: DateTime(2026, 8, 19),
        room: room,
      ),
    );

    test('pending incoming request locks the room', () async {
      final cache = await cacheWith({});
      final room = newRoom();
      room.lastEvent = request(room);
      // The server would accept the send: we created the room.
      expect(room.canSendDefaultMessages, isTrue);
      expect(canSendInRoom(room, cache), isFalse);
    });

    test('a request behind a call-to-connect ring stays locked', () async {
      final cache = await cacheWith({});
      final room = newRoom();
      ContactRequestEventIndex.record(request(room));
      room.lastEvent = callInvite(room);
      expect(canSendInRoom(room, cache), isFalse);
    });

    test('the same room unlocks once the requester is a contact', () async {
      final cache = await cacheWith({});
      final room = newRoom();
      room.lastEvent = request(room);
      expect(canSendInRoom(room, cache), isFalse);

      final revision = cache.revision.value;
      SharedPreferences.setMockInitialValues(<String, Object>{
        ContactsCache.storageKey: jsonEncode({'@bob:server': 'Bob'}),
      });
      cache.loadFromStore(await SharedPreferences.getInstance());
      expect(cache.revision.value, greaterThan(revision));
      expect(canSendInRoom(room, cache), isTrue);
    });

    test('a normal DM can send', () async {
      final cache = await cacheWith({'@bob:server': 'Bob'});
      final room = newRoom();
      room.lastEvent = message(room);
      expect(canSendInRoom(room, cache), isTrue);
    });

    test('no power to send stays locked', () async {
      final cache = await cacheWith({});
      final room = newRoom();
      room.lastEvent = message(room);
      lockPowerLevels(room);
      expect(room.canSendDefaultMessages, isFalse);
      expect(canSendInRoom(room, cache), isFalse);
    });

    test('the requester side follows power levels only', () async {
      final cache = await cacheWith({});
      final room = newRoom();
      room.lastEvent = request(room, sender: client.userID!);
      expect(pendingIncomingContactRequest(room, cache), isNull);
      expect(canSendInRoom(room, cache), isTrue);
      lockPowerLevels(room);
      expect(canSendInRoom(room, cache), isFalse);
    });
  });

  group('canChangeStateInRoom (gate P1 side channels)', () {
    const types = [
      EventTypes.RoomName,
      EventTypes.RoomTopic,
      EventTypes.RoomPinnedEvents,
      EventTypes.Encryption,
    ];

    test('a pending incoming request allows no state changes', () async {
      final cache = await cacheWith({});
      final room = newRoom();
      room.lastEvent = request(room);
      for (final type in types) {
        // We created the room: the server would take them.
        expect(room.canChangeStateEvent(type), isTrue, reason: type);
        expect(canChangeStateInRoom(room, cache, type), isFalse, reason: type);
      }
    });

    test('a request behind a call-to-connect ring stays locked', () async {
      final cache = await cacheWith({});
      final room = newRoom();
      ContactRequestEventIndex.record(request(room));
      room.lastEvent = callInvite(room);
      for (final type in types) {
        expect(canChangeStateInRoom(room, cache, type), isFalse, reason: type);
      }
    });

    test('accepted, or my own request, follows power levels', () async {
      final room = newRoom();
      room.lastEvent = request(room);
      final contacts = await cacheWith({'@bob:server': 'Bob'});
      for (final type in types) {
        expect(canChangeStateInRoom(room, contacts, type), isTrue);
      }

      final mine = newRoom();
      mine.lastEvent = request(mine, sender: client.userID!);
      final cache = await cacheWith({});
      expect(canChangeStateInRoom(mine, cache, EventTypes.RoomTopic), isTrue);
      mine.setState(
        Event(
          content: <String, dynamic>{'users_default': 0, 'state_default': 50},
          type: EventTypes.RoomPowerLevels,
          eventId: '\$pl${counter++}',
          senderId: '@bob:server',
          stateKey: '',
          originServerTs: DateTime(2026, 8, 19),
          room: mine,
        ),
      );
      expect(canChangeStateInRoom(mine, cache, EventTypes.RoomTopic), isFalse);
    });
  });

  group('chatContactStatus (gate L6)', () {
    /// Marks [rooms] as DMs with their partners in `m.direct`, restoring the
    /// client's account data after the test.
    void directChats(Map<String, List<String>> rooms) {
      final previous = client.accountData['m.direct'];
      client.accountData['m.direct'] = BasicEvent(
        type: 'm.direct',
        content: rooms,
      );
      addTearDown(() {
        if (previous == null) {
          client.accountData.remove('m.direct');
        } else {
          client.accountData['m.direct'] = previous;
        }
      });
    }

    Event message(Room room) => Event(
      content: <String, dynamic>{'msgtype': 'm.text', 'body': 'hi'},
      type: EventTypes.Message,
      eventId: '\$msg${counter++}',
      senderId: '@bob:server',
      originServerTs: DateTime(2026, 8, 22),
      room: room,
    );

    test('a pending incoming request is unknown', () async {
      final cache = await cacheWith({});
      final room = newRoom();
      room.lastEvent = request(room);
      // The target's pending room isn't in m.direct before accept.
      expect(room.directChatMatrixID, isNull);
      expect(chatContactStatus(room, cache), ChatContactStatus.unknown);
    });

    test('a request behind a call-to-connect ring stays unknown', () async {
      final cache = await cacheWith({});
      final room = newRoom();
      ContactRequestEventIndex.record(request(room));
      room.lastEvent = callInvite(room);
      expect(chatContactStatus(room, cache), ChatContactStatus.unknown);
    });

    test('a DM with an accepted contact is verified', () async {
      final cache = await cacheWith({'@bob:server': 'Bob'});
      final room = newRoom();
      room.lastEvent = message(room);
      directChats({
        '@bob:server': [room.id],
      });
      expect(chatContactStatus(room, cache), ChatContactStatus.verified);
    });

    test('the accepted request room turns verified', () async {
      final room = newRoom();
      room.lastEvent = request(room);
      directChats({
        '@bob:server': [room.id],
      });
      expect(
        chatContactStatus(room, await cacheWith({})),
        ChatContactStatus.unknown,
      );
      expect(
        chatContactStatus(room, await cacheWith({'@bob:server': 'Bob'})),
        ChatContactStatus.verified,
      );
    });

    test('a DM with someone who is not a contact is none', () async {
      final cache = await cacheWith({});
      final room = newRoom();
      room.lastEvent = message(room);
      directChats({
        '@bob:server': [room.id],
      });
      expect(chatContactStatus(room, cache), ChatContactStatus.none);
    });

    test('a group is none, even with contacts in it', () async {
      final cache = await cacheWith({'@bob:server': 'Bob'});
      final room = newRoom();
      room.lastEvent = message(room);
      expect(room.directChatMatrixID, isNull);
      expect(chatContactStatus(room, cache), ChatContactStatus.none);
    });

    test("the requester's own pending room is none", () async {
      final cache = await cacheWith({});
      final room = newRoom();
      room.lastEvent = request(room, sender: client.userID!);
      directChats({
        '@bob:server': [room.id],
      });
      expect(
        contactRequestRoomTitle(room, cache, _NoL10n()),
        'Pending request',
      );
      expect(chatContactStatus(room, cache), ChatContactStatus.none);
    });

    test('self-chat is none', () async {
      final cache = await cacheWith({client.userID!: 'Me'});
      final room = newRoom();
      room.lastEvent = message(room);
      directChats({
        client.userID!: [room.id],
      });
      expect(chatContactStatus(room, cache), ChatContactStatus.none);
    });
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
  dynamic noSuchMethod(Invocation invocation) =>
      invocation.memberName == #pendingRequest ? 'Pending request' : '';
}
