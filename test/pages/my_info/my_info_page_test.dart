import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/pages/my_info/my_info_page.dart';
import 'package:fluffychat/pages/my_info/view_model/my_info_view_model.dart';
import 'package:fluffychat/utils/call_history/call_history_service.dart';
import 'package:fluffychat/utils/contacts/contacts_cache.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/trustwork/action_type_shortinfo_combo.dart';
import '../../design_goldens/golden_harness.dart';
import '../../utils/test_client.dart';
import '../../utils/trustwork_test_helpers.dart';

const secretBody = 'SECRET MESSAGE BODY';

void main() {
  late Client client;

  setUpAll(() async {
    client = await prepareTestClient(loggedIn: true);
  });

  Future<void> pump(WidgetTester tester, MyInfoState state) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      ContactsCache.storageKey: jsonEncode(<String, String>{}),
    });
    final prefs = await tester.runAsync(SharedPreferences.getInstance);
    final matrixState = TestMatrixState(client: client, store: prefs)
      ..contactsCache.loadFromStore(prefs!);
    await pumpDesignFrame(
      tester,
      Provider<MatrixState>.value(
        value: matrixState,
        child: MyInfoPage(
          createViewModel: () => MyInfoViewModel.fixed(
            state,
            client: client,
            callHistory: CallHistoryService(client),
          ),
        ),
      ),
      frame: const Size(393, 1088),
    );
  }

  testWidgets('empty recents, no settings entry (moved to the menu)', (
    tester,
  ) async {
    await pump(
      tester,
      const MyInfoState(mxid: '@u1:s', displayName: 'Me', loading: false),
    );
    expect(find.byKey(const Key('MyInfoRecentsEmpty')), findsOneWidget);
    expect(find.byKey(const Key('MyInfoSettingsTile')), findsNothing);
    expect(find.byKey(const Key('MyInfoSeeWhatYouShare')), findsOneWidget);
    expect(find.text('Me'), findsOneWidget);
  });

  testWidgets('pending request recents show no name or content', (
    tester,
  ) async {
    final now = DateTime(2025, 8, 20);
    final stranger = Room(id: '!stranger:server', client: client);
    final request = Event(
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
      originServerTs: now,
      room: stranger,
    );
    stranger.lastEvent = request;
    client.rooms.add(stranger);
    addTearDown(() => client.rooms.remove(stranger));

    await pump(
      tester,
      MyInfoState(
        mxid: '@u1:s',
        displayName: 'Me',
        loading: false,
        recents: [
          MyInfoRecent(
            actionType: RecentActionType.directMessage,
            roomId: stranger.id,
            time: now,
            event: request,
          ),
          MyInfoRecent(
            actionType: RecentActionType.missedCall,
            roomId: stranger.id,
            time: now,
            call: CallHistoryEntry(
              roomId: stranger.id,
              peerMxid: '@mallory:server',
              callId: 'c',
              startedAt: now,
              direction: CallHistoryDirection.incoming,
              outcome: CallOutcome.missed,
            ),
          ),
        ],
      ),
    );
    expect(find.byType(ActionTypeShortinfoCombo), findsNWidgets(2));
    expect(find.textContaining('Mallory'), findsNothing);
    expect(find.textContaining('mallory'), findsNothing);
    expect(find.textContaining(secretBody), findsNothing);
    expect(find.text('Contact request'), findsNWidgets(2));
  });
}
