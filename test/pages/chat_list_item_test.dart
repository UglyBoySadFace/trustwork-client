import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/pages/chat_list/chat_list_item.dart';
import 'package:fluffychat/pages/chat_list/unread_bubble.dart';
import 'package:fluffychat/utils/contact_request_room_title.dart';
import 'package:fluffychat/utils/contacts/contacts_cache.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/trustwork/contact_list_row.dart';
import '../design_goldens/golden_harness.dart';
import '../utils/test_client.dart';
import '../utils/trustwork_test_helpers.dart';

const secretBody = 'SECRET MESSAGE BODY';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Client client;
  var roomCounter = 0;

  setUpAll(() async {
    client = await prepareTestClient(loggedIn: true);
  });

  Room buildRoom({
    required String senderId,
    String requester = '@bob:server',
    String? initialMessage,
  }) {
    final room = Room(id: '!cr${roomCounter++}:server', client: client);
    room.lastEvent = Event(
      content: <String, dynamic>{
        'request_id': 7,
        'requester_matrix_id': requester,
        'requester_display_name': 'Bob',
        'target_matrix_id': senderId == client.userID
            ? '@42055566677:server'
            : client.userID,
        'status': 'pending',
        'initial_message': ?initialMessage,
        // A body must never leak into the list for pending requests.
        'body': secretBody,
      },
      type: 'com.trustwork.contact_request',
      eventId: '\$cr$roomCounter',
      senderId: senderId,
      originServerTs: DateTime(2026, 8, 20),
      room: room,
    );
    return room;
  }

  Future<void> pump(
    WidgetTester tester,
    Room room, {
    Map<String, String> contacts = const {},
  }) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      ContactsCache.storageKey: jsonEncode(contacts),
    });
    final prefs = await tester.runAsync(SharedPreferences.getInstance);
    final state = TestMatrixState(client: client, store: prefs)
      ..contactsCache.loadFromStore(prefs!);
    await pumpDesignFrame(
      tester,
      Provider<MatrixState>.value(
        value: state,
        child: Scaffold(
          body: ListView(children: [ChatListItem(room, onTap: () {})]),
        ),
      ),
      frame: const Size(393, 400),
    );
  }

  testWidgets('incoming request from a non-contact renders unknown', (
    tester,
  ) async {
    await pump(
      tester,
      buildRoom(senderId: '@bob:server', initialMessage: 'Hi, it is Bob'),
    );
    final row = tester.widget<ContactListRow>(find.byType(ContactListRow));
    expect(row.unknown, isTrue);
    expect(row.unreadCount, 1);
    expect(find.text('Bob (unknown)', findRichText: true), findsOneWidget);
    expect(find.text('Hi, it is Bob'), findsOneWidget);
    expect(find.textContaining(secretBody), findsNothing);
    expect(
      tester.widget<UnreadBubble>(find.byType(UnreadBubble)).orange,
      isTrue,
    );
    expect(find.text('1'), findsOneWidget);
    final avatar = tester.widget<Avatar>(find.byType(Avatar));
    expect(avatar.identity, AvatarIdentity.unknown);
    expect(avatar.unknownStyle, AvatarUnknownStyle.ringed);
  });

  testWidgets('request followed by a call invite stays unknown', (
    tester,
  ) async {
    ContactRequestEventIndex.reset();
    final room = buildRoom(
      senderId: '@bob:server',
      initialMessage: 'Hi, it is Bob',
    );
    // A stranger's call-to-connect ring lands after the request.
    ContactRequestEventIndex.record(room.lastEvent!);
    room.lastEvent = Event(
      content: <String, dynamic>{
        'call_id': 'ring1',
        'version': '1',
        'lifetime': 60000,
        'offer': {'type': 'offer', 'sdp': 'v=0'},
        'body': secretBody,
      },
      type: EventTypes.CallInvite,
      eventId: '\$ring$roomCounter',
      senderId: '@bob:server',
      originServerTs: DateTime(2026, 8, 21),
      room: room,
    );
    await pump(tester, room);
    final row = tester.widget<ContactListRow>(find.byType(ContactListRow));
    expect(row.unknown, isTrue);
    expect(row.unreadCount, 1);
    expect(find.text('Bob (unknown)', findRichText: true), findsOneWidget);
    expect(find.text('Hi, it is Bob'), findsOneWidget);
    expect(find.textContaining(secretBody), findsNothing);
    expect(find.textContaining('call', findRichText: true), findsNothing);
    ContactRequestEventIndex.reset();
  });

  testWidgets('incoming request without initial message', (tester) async {
    await pump(tester, buildRoom(senderId: '@bob:server'));
    expect(
      tester.widget<ContactListRow>(find.byType(ContactListRow)).unknown,
      isTrue,
    );
    expect(find.text('Contact request'), findsOneWidget);
    expect(find.textContaining(secretBody), findsNothing);
  });

  testWidgets('request from an accepted contact is not unknown', (
    tester,
  ) async {
    await pump(
      tester,
      buildRoom(senderId: '@bob:server'),
      contacts: {'@bob:server': 'Bob Contact'},
    );
    expect(
      tester.widget<ContactListRow>(find.byType(ContactListRow)).unknown,
      isFalse,
    );
    expect(find.text('Bob Contact', findRichText: true), findsOneWidget);
    expect(find.textContaining('(unknown)', findRichText: true), findsNothing);
    expect(find.textContaining(secretBody), findsNothing);
  });

  testWidgets('outgoing pending request is not unknown', (tester) async {
    await pump(
      tester,
      buildRoom(senderId: client.userID!, requester: client.userID!),
    );
    expect(
      tester.widget<ContactListRow>(find.byType(ContactListRow)).unknown,
      isFalse,
    );
    expect(find.text('420 555 666 77', findRichText: true), findsOneWidget);
    expect(find.text('Request sent, waiting for a reply'), findsOneWidget);
  });
}
