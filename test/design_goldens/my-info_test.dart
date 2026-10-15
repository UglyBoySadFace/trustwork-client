// ignore_for_file: file_names

import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix/matrix.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/my_info/my_info_page.dart';
import 'package:fluffychat/pages/my_info/view_model/my_info_view_model.dart';
import 'package:fluffychat/utils/call_history/call_history_service.dart';
import 'package:fluffychat/utils/contacts/contacts_cache.dart';
import 'package:fluffychat/widgets/layouts/trustwork_tab_shell.dart';
import 'package:fluffychat/widgets/matrix.dart';
import '../utils/test_client.dart';
import '../utils/trustwork_test_helpers.dart';

const _slug = 'my-info';
const _frame = Size(393, 1088);

/// Frame insets: the 48pt Upper NavBar sits under the frame's 50pt status
/// bar (y 50–98), and the bottom bar ends at y 1046.
const _topInset = 50.0;
const _bottomInset = 42.0;

const _preview =
    'Perfect, thanks for sorting that out. Perfect, thanks for sorting that out.';

/// The user's OWN My Info page, built from the 2026-09 Dark-6 frame (decision
/// B2; in the 2026-10-09 snapshot Dark-6 is Last call information), inside the real
/// [TrustworkTabShell] with the My Info tab On.
///
/// Expected differences from the design PNG:
/// - header title "My Info" with no back arrow (tab root), not "Contact
///   information" (B2); link reads "See what you share" (no contact name);
/// - no Message (+) / Call buttons beside the avatar (own page, B2);
/// - no ADDRESS / AGE value rows (B3: no own values from `GET /me`);
/// - no Settings row under RECENTS (Settings moved to the Chats tab's menu);
/// - initials instead of the photo; recents avatars show initials;
/// - call rows preview the room name, message rows the message; time labels
///   are a fixed past date ("Aug 20"), not "Yesterday";
/// - rows are 62px (ContactListRow) vs ~76px in the frame, so the list ends
///   higher; flag emoji renders as a box; no status bar; hand-authored icons.
void main() {
  late Client client;

  setUpAll(() async {
    client = await prepareTestClient(loggedIn: true);
  });

  testWidgets(_slug, (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      ContactsCache.storageKey: jsonEncode(<String, String>{}),
    });
    final prefs = await tester.runAsync(SharedPreferences.getInstance);
    await tester.runAsync(() => AppSettings.init(loadWebConfigFile: false));
    final state = TestMatrixState(client: client, store: prefs)
      ..contactsCache.loadFromStore(prefs!);

    final date = DateTime(2025, 8, 20, 12);
    Room room(String id) {
      final r = Room(id: id, client: client);
      r.setState(
        Event(
          content: <String, dynamic>{'name': 'Jméno Příjmení'},
          type: EventTypes.RoomName,
          stateKey: '',
          eventId: '\$name$id',
          senderId: '@bob:server',
          originServerTs: date,
          room: r,
        ),
      );
      r.lastEvent = Event(
        content: <String, dynamic>{'msgtype': 'm.text', 'body': _preview},
        type: EventTypes.Message,
        eventId: '\$msg$id',
        senderId: '@bob:server',
        originServerTs: date,
        room: r,
      );
      client.rooms.add(r);
      addTearDown(() => client.rooms.remove(r));
      return r;
    }

    final dm = room('!dm:server');
    final group = room('!group:server');
    CallHistoryEntry call(
      int n,
      CallHistoryDirection direction,
      CallOutcome outcome,
    ) => CallHistoryEntry(
      roomId: dm.id,
      peerMxid: '@bob:server',
      callId: 'call$n',
      startedAt: date.subtract(Duration(minutes: n)),
      direction: direction,
      outcome: outcome,
    );

    final myInfo = MyInfoState(
      mxid: '@u420776836170:trustwork.onmatrix.chat',
      displayName: 'Jméno Příjmení',
      statusMessage: 'Textovej status',
      loading: false,
      recents: [
        MyInfoRecent(
          actionType: RecentActionType.directMessage,
          roomId: dm.id,
          time: date,
          event: dm.lastEvent,
        ),
        MyInfoRecent(
          actionType: RecentActionType.groupChat,
          roomId: group.id,
          time: date,
          event: group.lastEvent,
        ),
        for (final (n, dir, outcome, type) in [
          (
            1,
            CallHistoryDirection.incoming,
            CallOutcome.missed,
            RecentActionType.missedCall,
          ),
          (
            2,
            CallHistoryDirection.outgoing,
            CallOutcome.answered,
            RecentActionType.outgoingCall,
          ),
          (
            3,
            CallHistoryDirection.incoming,
            CallOutcome.answered,
            RecentActionType.incomingCall,
          ),
        ])
          MyInfoRecent(
            actionType: type,
            roomId: dm.id,
            time: date,
            call: call(n, dir, outcome),
          ),
      ],
    );

    tester.view.physicalSize = _frame * 2;
    tester.view.devicePixelRatio = 2;
    tester.view.padding = const FakeViewPadding(
      top: _topInset * 2,
      bottom: _bottomInset * 2,
    );
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: '/me',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) =>
              TrustworkTabShell(navigationShell: shell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(path: '/rooms', builder: (_, _) => const SizedBox()),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(path: '/calls', builder: (_, _) => const SizedBox()),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/me',
                  builder: (_, _) => MyInfoPage(
                    createViewModel: () => MyInfoViewModel.fixed(
                      myInfo,
                      client: client,
                      callHistory: CallHistoryService(client),
                    ),
                  ),
                ),
              ],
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
          themeMode: ThemeMode.dark,
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          routerConfig: router,
          builder: (context, child) =>
              Provider<MatrixState>.value(value: state, child: child!),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('TRUSTWORK ID: 420 776 836 170'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$_slug.png'),
    );

    await tester.pumpWidget(const SizedBox.shrink());
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(seconds: 5));
    }
  });
}
