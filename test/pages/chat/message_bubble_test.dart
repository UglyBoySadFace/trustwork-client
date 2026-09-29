// ignore_for_file: implementation_imports

import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';
import 'package:matrix/src/models/timeline_chunk.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/chat/events/bubble_meta.dart';
import 'package:fluffychat/pages/chat/events/chat_bubble.dart';
import 'package:fluffychat/pages/chat/events/message.dart';
import 'package:fluffychat/utils/contact_request_room_title.dart';
import 'package:fluffychat/utils/contacts/contacts_cache.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/matrix.dart';
import '../../utils/test_client.dart';
import '../../utils/trustwork_test_helpers.dart';

const _contact = '@orel:server';
const _stranger = '@stranger:server';

/// `Message` in the timeline (plan 19): tone by sender, a tail only on the
/// last bubble of a same-sender run, no sender avatars or names in DMs, and
/// the group sender avatar and name kept elsewhere.
void main() {
  late Client client;
  late TestMatrixState matrix;
  var counter = 0;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      ContactsCache.storageKey: jsonEncode({_contact: 'Silný Orel'}),
    });
    await AppSettings.init(loadWebConfigFile: false);
    final prefs = await SharedPreferences.getInstance();
    client = await prepareTestClient(loggedIn: true);
    for (var i = 0; i < 200 && client.prevBatch == null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    client.backgroundSync = false;
    matrix = TestMatrixState(client: client, store: prefs)
      ..contactsCache.loadFromStore(prefs);
  });

  Room newRoom({required bool direct}) {
    final room = Room(id: '!bubbles${counter++}:server', client: client);
    for (final (id, name) in [
      (client.userID!, 'Me'),
      (_contact, 'Silný Orel'),
      (_stranger, 'Stranger'),
    ]) {
      room.setState(
        Event(
          type: EventTypes.RoomMember,
          content: <String, Object?>{'membership': 'join', 'displayname': name},
          senderId: id,
          stateKey: id,
          eventId: '\$member${counter++}',
          originServerTs: DateTime(2025, 10, 23),
          room: room,
        ),
      );
    }
    if (direct) {
      final previous = client.accountData['m.direct'];
      client.accountData['m.direct'] = BasicEvent(
        type: 'm.direct',
        content: {
          _contact: [room.id],
        },
      );
      addTearDown(() {
        if (previous == null) {
          client.accountData.remove('m.direct');
        } else {
          client.accountData['m.direct'] = previous;
        }
      });
    }
    return room;
  }

  Event text(Room room, String sender, String body, DateTime time) => Event(
    content: <String, dynamic>{'msgtype': 'm.text', 'body': body},
    type: EventTypes.Message,
    eventId: '\$${body.replaceAll(' ', '')}',
    senderId: sender,
    originServerTs: time,
    room: room,
  );

  /// Pumps [chronological] as the timeline renders it: newest first, each
  /// message with its older (`nextEvent`) and newer (`previousEvent`)
  /// neighbour.
  Future<void> pumpMessages(
    WidgetTester tester,
    Room room,
    List<Event> chronological,
  ) async {
    final events = chronological.reversed.toList();
    final timeline = Timeline(
      room: room,
      chunk: TimelineChunk(events: events),
    );
    addTearDown(timeline.cancelSubscriptions);
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Builder(
        builder: (context) => MaterialApp(
          theme: FluffyThemes.buildTheme(context, Brightness.dark),
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          home: Provider<MatrixState>.value(
            value: matrix,
            child: Scaffold(
              body: ListView(
                reverse: true,
                children: [
                  for (var i = 0; i < events.length; i++)
                    Message(
                      events[i],
                      key: ValueKey(events[i].eventId),
                      nextEvent: i + 1 < events.length ? events[i + 1] : null,
                      previousEvent: i > 0 ? events[i - 1] : null,
                      onSelect: (_) {},
                      onInfoTab: (_) {},
                      scrollToEventId: (_) {},
                      onSwipe: () {},
                      onMention: () {},
                      onEdit: () {},
                      enterThread: null,
                      singleSelected: false,
                      timeline: timeline,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  ChatBubble bubbleOf(WidgetTester tester, String body) => tester.widget(
    find.ancestor(
      of: find.text(body, findRichText: true),
      matching: find.byType(ChatBubble),
    ),
  );

  testWidgets('DM: contact blue, own navy, a tail on every bubble, '
      'no avatars or names', (tester) async {
    final room = newRoom(direct: true);
    final own = client.userID!;
    await pumpMessages(tester, room, [
      text(room, _contact, 'in one', DateTime(2025, 10, 23, 18, 50)),
      text(room, _contact, 'in two', DateTime(2025, 10, 23, 18, 56)),
      text(room, own, 'out one', DateTime(2025, 10, 23, 18, 57)),
      text(room, own, 'out two', DateTime(2025, 10, 23, 18, 59)),
    ]);

    expect(bubbleOf(tester, 'in one').tone, BubbleTone.contact);
    // The frames draw a tail on consecutive bubbles too (verify
    // 2026-09-29 B3).
    expect(bubbleOf(tester, 'in one').tail, isTrue);
    expect(bubbleOf(tester, 'in two').tail, isTrue);
    expect(bubbleOf(tester, 'out one').tone, BubbleTone.own);
    expect(bubbleOf(tester, 'out one').tail, isTrue);
    expect(bubbleOf(tester, 'out two').tail, isTrue);
    expect(find.byType(Avatar), findsNothing);
    expect(find.text('Silný Orel'), findsNothing);
    // Every bubble carries its time.
    expect(find.byType(BubbleMeta), findsNWidgets(4));

    // Incoming bubbles start 8px in; the tail sits in that slot.
    final width = tester.getSize(find.byType(ListView)).width;
    expect(
      tester.getTopLeft(find.byType(ChatBubble).last).dx,
      8,
      reason: 'oldest (incoming) bubble',
    );
    expect(tester.getTopRight(find.byType(ChatBubble).first).dx, width - 8);
  });

  testWidgets('a new hour or a new day starts a new run', (tester) async {
    // In a group each run opens with the sender's avatar and name.
    final room = newRoom(direct: false);
    await pumpMessages(tester, room, [
      text(room, _contact, 'evening', DateTime(2025, 10, 23, 23, 50)),
      text(room, _contact, 'midnight', DateTime(2025, 10, 24, 0, 5)),
      text(room, _contact, 'same hour', DateTime(2025, 10, 24, 0, 30)),
      text(room, _contact, 'later', DateTime(2025, 10, 24, 2)),
    ]);
    expect(find.byType(Avatar), findsNWidgets(3));
    expect(find.text('Silný Orel'), findsNWidgets(3));
    for (final body in ['evening', 'midnight', 'same hour', 'later']) {
      expect(bubbleOf(tester, body).tail, isTrue, reason: body);
    }

    // Let the avatars' presence and profile lookups time out.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 11));
  });

  testWidgets('group: sender avatar and name on the first of a run, '
      'orange for a non-contact', (tester) async {
    final room = newRoom(direct: false);
    await pumpMessages(tester, room, [
      text(room, _contact, 'hello', DateTime(2025, 10, 23, 18, 50)),
      text(room, _stranger, 'hi one', DateTime(2025, 10, 23, 18, 51)),
      text(room, _stranger, 'hi two', DateTime(2025, 10, 23, 18, 52)),
    ]);
    expect(bubbleOf(tester, 'hello').tone, BubbleTone.contact);
    expect(bubbleOf(tester, 'hi one').tone, BubbleTone.unknown);
    expect(bubbleOf(tester, 'hi one').tail, isTrue);
    expect(bubbleOf(tester, 'hi two').tail, isTrue);
    // One avatar and one name per run.
    expect(find.byType(Avatar), findsNWidgets(2));
    expect(find.text('Silný Orel'), findsOneWidget);
    expect(find.text(_stranger), findsOneWidget);

    // Let the avatars' presence and profile lookups time out.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 11));
  });

  Event contactRequest(Room room, {required bool incoming}) => Event(
    type: contactRequestEventType,
    content: <String, Object?>{
      'request_id': 5,
      'requester_matrix_id': incoming ? _stranger : client.userID,
      'requester_display_name': 'John Doe',
      'target_matrix_id': incoming ? client.userID : _stranger,
      'status': 'pending',
      'initial_message': 'Hi, it is me',
    },
    senderId: incoming ? _stranger : client.userID!,
    eventId: '\$request${counter++}',
    originServerTs: DateTime(2025, 10, 23, 18, 56),
    room: room,
  );

  testWidgets('incoming contact request (plan 21): a system row and one '
      'orange bubble with its time, no sender avatar or name', (tester) async {
    // Not in m.direct before accept, like the target's pending room.
    final room = newRoom(direct: false);
    await pumpMessages(tester, room, [contactRequest(room, incoming: true)]);

    expect(find.text('John Doe wants to connect'), findsOneWidget);
    // The card draws its own bubble; Message doesn't wrap it in another.
    expect(find.byType(ChatBubble), findsOneWidget);
    expect(bubbleOf(tester, 'Hi, it is me').tone, BubbleTone.unknown);
    expect(bubbleOf(tester, 'Hi, it is me').tail, isTrue);
    expect(find.byType(BubbleMeta), findsOneWidget);
    expect(find.byType(Avatar), findsNothing);
    expect(find.text(_stranger), findsNothing);
    expect(find.text('Stranger'), findsNothing);
    // Lined up with every incoming bubble: the tail slot starts 8px in.
    expect(tester.getTopLeft(find.byType(ChatBubble)).dx, 8);
  });

  testWidgets("the requester's own request stays a card in an own bubble", (
    tester,
  ) async {
    final room = newRoom(direct: false);
    await pumpMessages(tester, room, [contactRequest(room, incoming: false)]);

    expect(find.text('Connection request sent'), findsOneWidget);
    expect(find.byType(Card), findsOneWidget);
    expect(
      tester.widget<ChatBubble>(find.byType(ChatBubble)).tone,
      BubbleTone.own,
    );
    expect(find.text('Hi, it is me'), findsNothing);
  });
}
