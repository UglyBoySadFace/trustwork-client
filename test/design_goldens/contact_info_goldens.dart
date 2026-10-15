import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:api_client/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix/matrix.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/contact_info/contact_info_page.dart';
import 'package:fluffychat/pages/contact_info/view_model/contact_info_view_model.dart';
import 'package:fluffychat/utils/call_history/call_history_service.dart';
import 'package:fluffychat/utils/contacts/contacts_cache.dart';
import 'package:fluffychat/utils/voip_plugin.dart';
import 'package:fluffychat/widgets/layouts/trustwork_tab_shell.dart';
import 'package:fluffychat/widgets/matrix.dart';
import '../utils/trustwork_test_helpers.dart';

const contactInfoFrame = Size(393, 1088);
const contactInfoPartner = '@u420776836170:trustwork.onmatrix.chat';
const contactInfoName = 'Jméno Příjmení';
const contactInfoDmId = '!contactdm:server';
const contactInfoGroupId = '!contactgroup:server';
const contactInfoPreview =
    'Perfect, thanks for sorting that out. Perfect, thanks for sorting that out.';

/// Frame insets: the 48pt Upper NavBar sits under the frame's 50pt status
/// bar, and the bottom bar ends 42pt above the frame's bottom.
const _topInset = 50.0;
const _bottomInset = 42.0;

final _date = DateTime(2025, 8, 20, 12);

/// What the contact shares with us (Dark-7: "Blechová 18, Prague 5", 47).
final contactInfoShared = SharedData(
  (b) => b
    ..streetFull = 'Blechová 18, Prague 5'
    ..fullAge = 47,
);

/// Dark-6 / -8: incoming call on 8. 10. 2026 at 17:04, 15 min 12 sec.
final contactInfoLastCall = CallHistoryEntry(
  roomId: contactInfoDmId,
  peerMxid: contactInfoPartner,
  callId: 'last',
  startedAt: DateTime(2026, 10, 8, 17, 4),
  direction: CallHistoryDirection.incoming,
  outcome: CallOutcome.answered,
  duration: const Duration(minutes: 15, seconds: 12),
);

/// Adds the contact's DM (in `m.direct`) and a group they are a joined member
/// of to [client], both ending in [contactInfoPreview]. Removed on teardown.
void seedContactRooms(Client client) {
  final previous = client.accountData['m.direct'];
  client.accountData['m.direct'] = BasicEvent(
    type: 'm.direct',
    content: {
      contactInfoPartner: [contactInfoDmId],
    },
  );
  Room room(String id, String name) {
    final r = Room(id: id, client: client, membership: Membership.join);
    r.setState(
      Event(
        content: <String, dynamic>{'name': name},
        type: EventTypes.RoomName,
        stateKey: '',
        eventId: '\$name$id',
        senderId: contactInfoPartner,
        originServerTs: _date,
        room: r,
      ),
    );
    r.setState(
      Event(
        content: <String, dynamic>{'membership': 'join'},
        type: EventTypes.RoomMember,
        stateKey: contactInfoPartner,
        eventId: '\$member$id',
        senderId: contactInfoPartner,
        originServerTs: _date,
        room: r,
      ),
    );
    r.lastEvent = Event(
      content: <String, dynamic>{
        'msgtype': 'm.text',
        'body': contactInfoPreview,
      },
      type: EventTypes.Message,
      eventId: '\$msg$id',
      senderId: contactInfoPartner,
      originServerTs: _date,
      room: r,
    );
    client.rooms.add(r);
    return r;
  }

  final dm = room(contactInfoDmId, contactInfoName);
  final group = room(contactInfoGroupId, 'Group');
  addTearDown(() {
    client.rooms.removeWhere((r) => r == dm || r == group);
    if (previous == null) {
      client.accountData.remove('m.direct');
    } else {
      client.accountData['m.direct'] = previous;
    }
  });
}

/// Recents in the Dark-7 order (DM, group, missed, outgoing, incoming) plus
/// [extraCalls] older calls, derived with the real
/// [ContactInfoViewModel.contactRecents].
List<CallHistoryEntry> contactInfoCalls({int extraCalls = 2}) {
  CallHistoryEntry call(
    int n,
    CallHistoryDirection direction,
    CallOutcome outcome, {
    Duration? duration,
  }) => CallHistoryEntry(
    roomId: contactInfoDmId,
    peerMxid: contactInfoPartner,
    callId: 'call$n',
    startedAt: _date.subtract(Duration(minutes: n)),
    direction: direction,
    outcome: outcome,
    duration: duration,
  );
  return [
    call(1, CallHistoryDirection.incoming, CallOutcome.missed),
    call(
      2,
      CallHistoryDirection.outgoing,
      CallOutcome.answered,
      duration: const Duration(minutes: 3, seconds: 5),
    ),
    call(
      3,
      CallHistoryDirection.incoming,
      CallOutcome.answered,
      duration: const Duration(minutes: 15, seconds: 12),
    ),
    for (var i = 0; i < extraCalls; i++)
      call(10 + i, CallHistoryDirection.outgoing, CallOutcome.cancelled),
  ];
}

/// Pumps [ContactInfoPage] at its real route inside the real
/// [TrustworkTabShell] (which hides the tab bar on sub-pages) with a frozen
/// view model. Call [seedContactRooms] first.
Future<void> pumpContactInfo(
  WidgetTester tester,
  Client client, {
  required ContactInfoMode mode,
  ContactInfoState? state,
  Brightness brightness = Brightness.dark,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    ContactsCache.storageKey: jsonEncode(<String, String>{
      contactInfoPartner: contactInfoName,
    }),
  });
  final prefs = await tester.runAsync(SharedPreferences.getInstance);
  await tester.runAsync(() => AppSettings.init(loadWebConfigFile: false));
  final matrixState = TestMatrixState(client: client, store: prefs)
    ..contactsCache.loadFromStore(prefs!)
    ..voipPlugin = _NoCallsVoipPlugin();

  final pageState =
      state ??
      ContactInfoState(
        statusMessage: 'Textovej status',
        sharedData: contactInfoShared,
        call: contactInfoLastCall,
        recents: ContactInfoViewModel.contactRecents(
          rooms: client.rooms,
          calls: contactInfoCalls(),
          contactMxid: contactInfoPartner,
          directRoomId: contactInfoDmId,
        ),
      );

  tester.view.physicalSize = contactInfoFrame * 2;
  tester.view.devicePixelRatio = 2;
  tester.view.padding = const FakeViewPadding(
    top: _topInset * 2,
    bottom: _bottomInset * 2,
  );
  addTearDown(tester.view.reset);

  Widget page(GoRouterState _) => ContactInfoPage(
    roomId: contactInfoDmId,
    mode: mode,
    createViewModel: () => ContactInfoViewModel.fixed(
      pageState,
      client: client,
      roomId: contactInfoDmId,
      contactMxid: contactInfoPartner,
      callHistory: CallHistoryService(client),
    ),
  );
  final contactMode = mode == ContactInfoMode.contact;
  final router = GoRouter(
    initialLocation: contactMode
        ? '/rooms/$contactInfoDmId/contact'
        : '/calls/$contactInfoDmId',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) =>
            TrustworkTabShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/rooms',
                builder: (_, _) => const SizedBox(),
                routes: [
                  GoRoute(
                    path: ':roomid',
                    builder: (_, _) => const SizedBox(),
                    routes: [
                      GoRoute(
                        path: 'contact',
                        builder: (_, state) => page(state),
                        routes: [
                          GoRoute(
                            path: 'sharing/:contactId',
                            builder: (_, state) => Text(
                              'Sharing ${state.pathParameters['contactId']}',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/calls',
                builder: (_, _) => const SizedBox(),
                routes: [
                  GoRoute(path: ':roomid', builder: (_, state) => page(state)),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/me', builder: (_, _) => const SizedBox())],
          ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    Builder(
      builder: (context) => MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: FluffyThemes.buildTheme(context, Brightness.light),
        darkTheme: FluffyThemes.buildTheme(context, Brightness.dark),
        themeMode: brightness == Brightness.dark
            ? ThemeMode.dark
            : ThemeMode.light,
        localizationsDelegates: L10n.localizationsDelegates,
        supportedLocales: L10n.supportedLocales,
        routerConfig: router,
        builder: (context, child) =>
            Provider<MatrixState>.value(value: matrixState, child: child!),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

/// Unmounts the page and lets image/avatar timers run out.
Future<void> tearDownContactInfo(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(seconds: 5));
  }
}

/// One Dark-6..9 golden. [prepare] runs between pumping and the snapshot
/// (e.g. tapping more / View All).
Future<void> contactInfoGoldenTest(
  WidgetTester tester,
  Client client, {
  required String slug,
  required ContactInfoMode mode,
  Future<void> Function(WidgetTester tester)? prepare,
}) async {
  seedContactRooms(client);
  await pumpContactInfo(tester, client, mode: mode);
  await prepare?.call(tester);
  expect(find.text('TRUSTWORK ID: 420 776 836 170'), findsOneWidget);
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/$slug.png'),
  );
  await tearDownContactInfo(tester);
}

/// Stands in for [MatrixState.voipPlugin]: the page only checks that one
/// exists to enable the Call button.
class _NoCallsVoipPlugin extends Fake implements VoipPlugin {}
