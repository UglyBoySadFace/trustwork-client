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
import 'package:fluffychat/pages/calls/calls_page.dart';
import 'package:fluffychat/pages/chat_list/chat_list.dart';
import 'package:fluffychat/pages/my_info/my_info_page.dart';
import 'package:fluffychat/utils/contact_request_room_title.dart';
import 'package:fluffychat/utils/contacts/contacts_cache.dart';
import 'package:fluffychat/utils/extra_id_stamps.dart';
import 'package:fluffychat/widgets/layouts/trustwork_tab_shell.dart';
import 'package:fluffychat/widgets/matrix.dart';
import '../utils/test_client.dart';
import '../utils/trustwork_test_helpers.dart';

const _frame = Size(393, 852);

/// Frame insets: the 48pt Upper NavBar sits under the frames' 50pt status
/// bar (y 50–98 in Dark-1 / Light-2), and the bottom bar ends at y 822.
const _topInset = 50.0;
const _bottomInset = 30.0;

/// Fixed past date so the row labels never depend on today.
final _date = DateTime(2025, 8, 20);

const _contacts = <(String, String, int)>[
  ('@moudry:server', 'Moudrý Sova', 0),
  ('@medved:server', 'Velký Medvěd', 2),
  ('@jezek:server', 'Rychlý Ježek', 0),
  ('@rys:server', 'Hbitý Rys', 0),
  ('@orel:server', 'Silný Orel', 0),
  ('@jelen:server', 'Divoký Jelen', 2),
  ('@liska:server', 'Šťastný Liška', 0),
  ('@lisak:server', 'Malý Lišák', 0),
  ('@vlcek:server', 'Tichý Vlček', 0),
  ('@havran:server', 'Jasný Havran', 0),
];

const _preview =
    'What was last action with the contact or part of message up to 2 lines';

/// Golden of the Chats tab (Dark-1 / Light-2): the real [TrustworkTabShell]
/// and [ChatList] under a minimal router, with the search bar open and one
/// pending incoming request that sorts third in the client but is pinned on
/// top.
///
/// [businessRequest] sends the pending request on behalf of a company
/// (Figma 1745:6051, the business row). [extraId] is the Extra ID of mine
/// the pending request came through (Figma 1739:4774, "Via Extra ID").
void chatListGoldenTest({
  required String slug,
  required Brightness brightness,
  bool businessRequest = false,
  ExtraIdStamp? extraId,
}) {
  late Client client;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await AppSettings.init(loadWebConfigFile: false);
    client = await prepareTestClient(loggedIn: true);
    for (var i = 0; i < 200 && client.prevBatch == null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    client.backgroundSync = false;
  });

  testWidgets(slug, (tester) async {
    ContactRequestEventIndex.reset();
    ExtraIdStamps.instance.value = {1: ?extraId};
    addTearDown(ExtraIdStamps.instance.clear);
    client.rooms.clear();
    final direct = <String, List<String>>{};
    for (final (i, (mxid, _, unread)) in _contacts.indexed) {
      final room = Room(
        id: '!dm$i:server',
        client: client,
        notificationCount: unread,
        // Read up to the last message: no unread dot on quiet rows.
        receiptState: LatestReceiptState.fromJson({
          'global': {
            'latest': {'e': '\$msg$i', 'ts': _date.millisecondsSinceEpoch},
          },
        }),
      );
      direct[mxid] = [room.id];
      room.lastEvent = Event(
        content: <String, dynamic>{'msgtype': 'm.text', 'body': _preview},
        type: EventTypes.Message,
        eventId: '\$msg$i',
        senderId: mxid,
        originServerTs: _date,
        room: room,
      );
      client.rooms.add(room);
    }
    final request = Room(id: '!request:server', client: client);
    request.lastEvent = Event(
      content: <String, dynamic>{
        'request_id': 1,
        'requester_matrix_id': '@john:server',
        'requester_display_name': 'John Doe',
        'target_matrix_id': client.userID,
        'initial_message': 'Messages from UNKNOWN number',
        if (businessRequest)
          'business': {
            'id': 7,
            'name': 'Name of the company',
            'description': null,
            'logo_url': null,
          },
      },
      type: contactRequestEventType,
      eventId: r'$request',
      senderId: '@john:server',
      originServerTs: _date,
      room: request,
    );
    client.rooms.insert(2, request);
    client.accountData['m.direct'] = BasicEvent(
      type: 'm.direct',
      content: direct,
    );

    SharedPreferences.setMockInitialValues(<String, Object>{
      ContactsCache.storageKey: jsonEncode({
        for (final (mxid, name, _) in _contacts) mxid: name,
      }),
    });
    final prefs = await tester.runAsync(SharedPreferences.getInstance);
    final state = TestMatrixState(client: client, store: prefs)
      ..contactsCache.loadFromStore(prefs!);

    tester.view.physicalSize = _frame * 2;
    tester.view.devicePixelRatio = 2;
    tester.view.padding = const FakeViewPadding(
      top: _topInset * 2,
      bottom: _bottomInset * 2,
    );
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: '/rooms',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) =>
              TrustworkTabShell(navigationShell: shell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/rooms',
                  builder: (_, _) => const ChatList(activeChat: null),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(path: '/calls', builder: (_, _) => const CallsPage()),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(path: '/me', builder: (_, _) => const MyInfoPage()),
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
          themeMode: brightness == Brightness.dark
              ? ThemeMode.dark
              : ThemeMode.light,
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          routerConfig: router,
          builder: (context, child) =>
              Provider<MatrixState>.value(value: state, child: child!),
        ),
      ),
    );
    // No pumpAndSettle: the focused search field blinks forever.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Search bar open with an empty query, as in the frame: open it, focus
    // the attached field, then leave search mode while keeping the focus
    // (the header stays open, the body shows the plain list).
    final controller = tester.state<ChatListController>(find.byType(ChatList));
    controller.startSearch();
    await tester.pump();
    controller.searchFocusNode.requestFocus();
    await tester.pump();
    controller.cancelSearch(unfocus: false);
    await tester.pump();
    // Let startSearch's 500ms search cooldown fire while still mounted.
    await tester.pump(const Duration(seconds: 1));

    // The pending request is pinned first.
    final firstRow = tester.getTopLeft(
      find.byKey(const Key('chat_list_item_!request:server')),
    );
    final secondRow = tester.getTopLeft(
      find.byKey(const Key('chat_list_item_!dm0:server')),
    );
    expect(firstRow.dy, lessThan(secondRow.dy));

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$slug.png'),
    );

    // Drain the fake API / database / rate-limit timers started by the list.
    await tester.pumpWidget(const SizedBox.shrink());
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(seconds: 5));
    }
  });
}
