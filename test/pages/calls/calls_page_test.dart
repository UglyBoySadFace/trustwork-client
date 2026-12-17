import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix/matrix.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/calls/calls_page.dart';
import 'package:fluffychat/utils/call_history/call_history_service.dart';
import 'package:fluffychat/utils/contacts/contacts_cache.dart';
import 'package:fluffychat/utils/voip_plugin.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/trustwork/contact_list_row.dart';
import 'package:fluffychat/widgets/trustwork/contact_list_switch_call.dart';
import '../../design_goldens/golden_harness.dart';
import '../../utils/fake_call_to_connect_voip.dart';
import '../../utils/test_client.dart';
import '../../utils/trustwork_test_helpers.dart';

const secretBody = 'SECRET MESSAGE BODY';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Client client;

  setUpAll(() async {
    client = await prepareTestClient(loggedIn: true);
  });

  // The seeded events are all there is: reading the client's other rooms from
  // the database would leave timers behind.
  CallHistoryService newService() =>
      CallHistoryService(client, loadEvents: (_) async => const []);

  Event invite(Room room, String sender, DateTime at, String callId) => Event(
    content: <String, dynamic>{'call_id': callId, 'version': '1'},
    type: EventTypes.CallInvite,
    eventId: '\$$callId',
    senderId: sender,
    originServerTs: at,
    room: room,
  );

  Future<void> pump(
    WidgetTester tester,
    CallHistoryService service, {
    Map<String, String> contacts = const {},
    VoipPlugin? voipPlugin,
  }) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      ContactsCache.storageKey: jsonEncode(contacts),
    });
    final prefs = await tester.runAsync(SharedPreferences.getInstance);
    final state = TestMatrixState(client: client, store: prefs)
      ..contactsCache.loadFromStore(prefs!)
      ..voipPlugin = voipPlugin;
    await pumpDesignFrame(
      tester,
      Provider<MatrixState>.value(
        value: state,
        child: CallsPage(service: service),
      ),
      frame: const Size(393, 600),
    );
  }

  testWidgets('empty state once loaded', (tester) async {
    final service = newService()
      ..debugSeed(Room(id: '!empty:server', client: client), const []);
    await pump(tester, service);
    expect(find.text('No calls yet'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a New call button, even with no calls yet', (tester) async {
    final service = newService()
      ..debugSeed(Room(id: '!empty:server', client: client), const []);
    await pump(tester, service);
    expect(find.byTooltip('New call'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('rows latest first; strangers show no name or content', (
    tester,
  ) async {
    final now = DateTime.now();
    final known = Room(id: '!known:server', client: client);
    final stranger = Room(id: '!stranger:server', client: client);
    stranger.lastEvent = Event(
      content: <String, dynamic>{
        'request_id': 1,
        'requester_matrix_id': '@mallory:server',
        'requester_display_name': 'Mallory',
        'target_matrix_id': client.userID,
        'initial_message': secretBody,
      },
      type: 'com.trustwork.contact_request',
      eventId: '\$cr',
      senderId: '@mallory:server',
      originServerTs: now.subtract(const Duration(minutes: 5)),
      room: stranger,
    );
    client.rooms.addAll([known, stranger]);
    addTearDown(
      () => client.rooms.removeWhere((r) => r == known || r == stranger),
    );

    final service = newService()
      ..debugSeed(known, [
        invite(
          known,
          '@bob:server',
          now.subtract(const Duration(hours: 1)),
          'k',
        ),
      ])
      ..debugSeed(stranger, [invite(stranger, '@mallory:server', now, 's')]);
    await pump(tester, service, contacts: {'@bob:server': 'Bob Contact'});

    final rows = tester.widgetList<ContactListRow>(find.byType(ContactListRow));
    expect(rows.map((r) => r.key), [
      const ValueKey('CallsRow-!stranger:server'),
      const ValueKey('CallsRow-!known:server'),
    ]);
    expect(rows.first.unknown, isTrue);
    expect(rows.first.name, isEmpty);
    expect(find.textContaining('Mallory'), findsNothing);
    expect(find.textContaining(secretBody), findsNothing);
    expect(find.textContaining('Missed call'), findsNWidgets(2));

    // Both are unseen missed calls.
    final switches = tester.widgetList<ContactListSwitchCall>(
      find.byType(ContactListSwitchCall),
    );
    expect(switches.map((s) => s.missedCount), [1, 1]);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a request of mine shows the number I called; both sides can '
      'be called back', (tester) async {
    final now = DateTime.now();
    Room requestRoom(String id, {required String from, required String to}) {
      final room = Room(id: id, client: client);
      room.lastEvent = Event(
        content: <String, dynamic>{
          'request_id': 1,
          'requester_matrix_id': from,
          'target_matrix_id': to,
        },
        type: 'com.trustwork.contact_request',
        eventId: '\$cr$id',
        senderId: from,
        originServerTs: now,
        room: room,
      );
      client.rooms.add(room);
      addTearDown(() => client.rooms.remove(room));
      return room;
    }

    const stranger = '@u420776836170:server';
    final mine = requestRoom('!mine:server', from: client.userID!, to: stranger);
    final theirs = requestRoom(
      '!theirs:server',
      from: '@mallory:server',
      to: client.userID!,
    );
    final service = newService()
      ..debugSeed(mine, [invite(mine, client.userID!, now, 'm')])
      ..debugSeed(theirs, [invite(theirs, '@mallory:server', now, 't')]);
    await pump(tester, service, voipPlugin: FakeVoipPlugin(FakeVoip(client)));

    final rows = {
      for (final row in tester.widgetList<ContactListRow>(
        find.byType(ContactListRow),
      ))
        row.key: row,
    };
    final mineRow = rows[const ValueKey('CallsRow-!mine:server')]!;
    final theirsRow = rows[const ValueKey('CallsRow-!theirs:server')]!;
    expect(mineRow.name, '420 776 836 170');
    expect(theirsRow.unknown, isTrue);
    for (final row in [mineRow, theirsRow]) {
      expect((row.trailingOverride! as ContactListSwitchCall).onCall, isNotNull);
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('tap: contacts open Last call information, others the chat', (
    tester,
  ) async {
    final now = DateTime.now();
    final contact = Room(id: '!contact:server', client: client);
    final other = Room(id: '!other:server', client: client);
    client.rooms.addAll([contact, other]);
    final previous = client.accountData['m.direct'];
    client.accountData['m.direct'] = BasicEvent(
      type: 'm.direct',
      content: {
        '@bob:server': [contact.id],
        '@carol:server': [other.id],
      },
    );
    addTearDown(() {
      client.rooms.removeWhere((r) => r == contact || r == other);
      if (previous == null) {
        client.accountData.remove('m.direct');
      } else {
        client.accountData['m.direct'] = previous;
      }
    });
    final service = newService()
      ..debugSeed(contact, [invite(contact, '@bob:server', now, 'c1')])
      ..debugSeed(other, [
        invite(
          other,
          '@carol:server',
          now.subtract(const Duration(hours: 1)),
          'o1',
        ),
      ]);

    SharedPreferences.setMockInitialValues(<String, Object>{
      ContactsCache.storageKey: jsonEncode({'@bob:server': 'Bob Contact'}),
    });
    final prefs = await tester.runAsync(SharedPreferences.getInstance);
    final state = TestMatrixState(client: client, store: prefs)
      ..contactsCache.loadFromStore(prefs!);
    final router = GoRouter(
      initialLocation: '/calls',
      routes: [
        GoRoute(
          path: '/calls',
          builder: (_, _) => CallsPage(service: service),
          routes: [
            GoRoute(
              path: ':roomid',
              builder: (_, s) => Text('LastCall ${s.uri}'),
            ),
          ],
        ),
        GoRoute(
          path: '/rooms/:roomid',
          builder: (_, s) => Text('Chat ${s.uri}'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      Builder(
        builder: (context) => MaterialApp.router(
          theme: FluffyThemes.buildTheme(context, Brightness.dark),
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          routerConfig: router,
          builder: (context, child) =>
              Provider<MatrixState>.value(value: state, child: child!),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('CallsRow-!contact:server')));
    await tester.pumpAndSettle();
    expect(
      find.text('LastCall /calls/!contact:server?call=c1'),
      findsOneWidget,
    );

    router.go('/calls');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('CallsRow-!other:server')));
    await tester.pumpAndSettle();
    expect(find.text('Chat /rooms/!other:server?from=calls'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 30));
  });
}
