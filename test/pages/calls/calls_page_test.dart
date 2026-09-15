import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/pages/calls/calls_page.dart';
import 'package:fluffychat/utils/call_history/call_history_service.dart';
import 'package:fluffychat/utils/contacts/contacts_cache.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/trustwork/contact_list_row.dart';
import 'package:fluffychat/widgets/trustwork/contact_list_switch_call.dart';
import '../../design_goldens/golden_harness.dart';
import '../../utils/test_client.dart';
import '../../utils/trustwork_test_helpers.dart';

const secretBody = 'SECRET MESSAGE BODY';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Client client;

  setUpAll(() async {
    client = await prepareTestClient(loggedIn: true);
  });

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
        child: CallsPage(service: service),
      ),
      frame: const Size(393, 600),
    );
  }

  testWidgets('empty state once loaded', (tester) async {
    final service = CallHistoryService(client)
      ..debugSeed(Room(id: '!empty:server', client: client), const []);
    await pump(tester, service);
    expect(find.text('No calls yet'), findsOneWidget);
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

    final service = CallHistoryService(client)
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
}
