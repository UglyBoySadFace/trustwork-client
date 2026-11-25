import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/chat/events/bubble_meta.dart';
import 'package:fluffychat/pages/chat/events/chat_bubble.dart';
import 'package:fluffychat/pages/chat/events/contact_request_bubble.dart';
import 'package:fluffychat/utils/contacts/contacts_cache.dart';
import 'package:fluffychat/widgets/matrix.dart';
import '../utils/test_client.dart';
import '../utils/trustwork_test_helpers.dart';

const roomId = '!1234:fakeServer.notExisting';

/// The request card in the timeline. The target's actions live in the
/// composer slot (`pending_request_action_bar_test.dart`); the card shows
/// the request and its outcome.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Client client;
  late Room room;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await AppSettings.init(loadWebConfigFile: false);
    client = await prepareTestClient(loggedIn: true);
    room = Room(id: roomId, client: client);
  });

  setUp(() async {
    mockSecureStorage();
    ContactRequestActions.reset();
  });

  Event buildEvent({
    required String senderId,
    int? requestId = 5,
    String? initialMessage,
    String? targetMatrixId,
  }) => Event(
    content: <String, dynamic>{
      'request_id': ?requestId,
      'requester_matrix_id': '@alice:server',
      'requester_display_name': 'Alice',
      'target_matrix_id': targetMatrixId ?? client.userID,
      'status': 'pending',
      'initial_message': ?initialMessage,
    },
    type: 'com.trustwork.contact_request',
    eventId: '\$request5',
    senderId: senderId,
    originServerTs: DateTime(2025, 10, 23, 18, 56),
    room: room,
  );

  Future<Widget> buildApp(
    Event event, {
    Map<String, String>? contacts,
    Brightness brightness = Brightness.dark,
  }) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      if (contacts != null) ContactsCache.storageKey: jsonEncode(contacts),
    });
    final prefs = await SharedPreferences.getInstance();
    final state = TestMatrixState(client: client, store: prefs)
      ..contactsCache.loadFromStore(prefs);
    return Builder(
      builder: (context) => MaterialApp(
        theme: FluffyThemes.buildTheme(context, brightness),
        localizationsDelegates: L10n.localizationsDelegates,
        supportedLocales: L10n.supportedLocales,
        home: Provider<MatrixState>.value(
          value: state,
          child: Scaffold(
            body: SingleChildScrollView(
              child: ContactRequestBubble(event: event),
            ),
          ),
        ),
      ),
    );
  }

  for (final brightness in Brightness.values) {
    testWidgets('target: system row above the initial message as an orange '
        'incoming bubble, no actions ($brightness)', (tester) async {
      await tester.pumpWidget(
        await buildApp(
          buildEvent(senderId: '@alice:server', initialMessage: 'Hi, it is me'),
          brightness: brightness,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Alice wants to connect'), findsOneWidget);
      final bubble = tester.widget<ChatBubble>(
        find.ancestor(
          of: find.text('Hi, it is me'),
          matching: find.byType(ChatBubble),
        ),
      );
      expect(bubble.tone, BubbleTone.unknown);
      expect(bubble.tail, isTrue);
      final meta = tester.widget<BubbleMeta>(find.byType(BubbleMeta));
      expect(meta.tone, BubbleTone.unknown);
      expect(meta.delivery, BubbleDelivery.none);
      expect(find.text('6:56 PM'), findsOneWidget);
      // The system row sits above the bubble, centred.
      final row = find.text('Alice wants to connect');
      expect(
        tester.getBottomLeft(row).dy,
        lessThan(tester.getTopLeft(find.byType(ChatBubble)).dy),
      );
      expect(
        tester.getCenter(row).dx,
        closeTo(tester.getCenter(find.byType(Scaffold)).dx, 0.5),
      );
      // Accept / Decline / Block / Request more info moved to the bar.
      for (final label in ['Accept', 'Decline', 'Block', 'Request more info']) {
        expect(find.text(label), findsNothing);
      }
      expect(find.byType(Card), findsNothing);
    });
  }

  testWidgets('target: a request sent for a business shows the company', (
    tester,
  ) async {
    final event = Event(
      content: <String, dynamic>{
        'request_id': 5,
        'requester_matrix_id': '@alice:server',
        'requester_display_name': 'Alice',
        'target_matrix_id': client.userID,
        'status': 'pending',
        'business': {
          'id': 3,
          'name': 'Acme',
          'description': 'We fix bikes',
          'logo_url': null,
        },
      },
      type: 'com.trustwork.contact_request',
      eventId: '\$request5',
      senderId: '@alice:server',
      originServerTs: DateTime(2025, 10, 23, 18, 56),
      room: room,
    );
    await tester.pumpWidget(await buildApp(event));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('ContactRequestBusiness')), findsOneWidget);
    expect(find.text('Acme'), findsOneWidget);
    expect(find.text('We fix bikes'), findsOneWidget);
    expect(find.text('Alice from Acme wants to connect'), findsOneWidget);
    expect(find.text('Alice wants to connect'), findsNothing);
  });

  testWidgets('target: a personal request shows no company', (tester) async {
    await tester.pumpWidget(
      await buildApp(buildEvent(senderId: '@alice:server')),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('ContactRequestBusiness')), findsNothing);
  });

  testWidgets('target: without an initial message there is no bubble', (
    tester,
  ) async {
    await tester.pumpWidget(
      await buildApp(buildEvent(senderId: '@alice:server')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Alice wants to connect'), findsOneWidget);
    expect(find.byType(ChatBubble), findsNothing);
  });

  testWidgets('target: an accepted request stays as history, now blue', (
    tester,
  ) async {
    await tester.pumpWidget(
      await buildApp(
        buildEvent(senderId: '@alice:server', initialMessage: 'Hi, it is me'),
        contacts: <String, String>{'@alice:server': 'Alice'},
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Alice wants to connect'), findsOneWidget);
    expect(find.text('You accepted this request.'), findsOneWidget);
    expect(
      tester.widget<ChatBubble>(find.byType(ChatBubble)).tone,
      BubbleTone.contact,
    );
  });

  testWidgets('sender sees a waiting card without the initial message', (
    tester,
  ) async {
    await tester.pumpWidget(
      await buildApp(
        buildEvent(
          senderId: client.userID!,
          targetMatrixId: '@bob:server',
          initialMessage: 'Hi, it is me',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Card), findsOneWidget);
    expect(find.text('Connection request sent'), findsOneWidget);
    expect(find.text('Waiting for @bob:server to respond.'), findsOneWidget);
    // The greeting is only rendered on the recipient side.
    expect(find.text('Hi, it is me'), findsNothing);
    expect(find.text('Accept'), findsNothing);
    expect(find.byType(ChatBubble), findsNothing);
  });

  testWidgets('sender sees accepted state once the target is a contact', (
    tester,
  ) async {
    await tester.pumpWidget(
      await buildApp(
        buildEvent(senderId: client.userID!, targetMatrixId: '@bob:server'),
        contacts: <String, String>{'@bob:server': 'Bob'},
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Connection request accepted'), findsOneWidget);
  });

  testWidgets('an event without request_id renders as invalid', (tester) async {
    await tester.pumpWidget(
      await buildApp(buildEvent(senderId: '@alice:server', requestId: null)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Invalid contact request event.'), findsOneWidget);
  });
}
