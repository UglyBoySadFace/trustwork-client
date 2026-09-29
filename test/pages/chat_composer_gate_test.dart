import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix/matrix.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/chat/chat.dart';
import 'package:fluffychat/pages/chat/chat_input_row.dart';
import 'package:fluffychat/utils/contact_request_room_title.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/trustwork/top_fade.dart';
import '../utils/test_client.dart';
import '../utils/trustwork_test_helpers.dart';

// FakeMatrixApi accepts arbitrary send PUTs for this room ID, which the accept
// flow needs (the com.trustwork.contact_accepted event).
const _roomId = '!1234:fakeServer.notExisting';
const _requester = '@stranger:server';

/// Gate P1: the target of an unaccepted incoming contact request gets no
/// composer, and gets one as soon as they accept, without leaving the room.
void main() {
  late Client client;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await AppSettings.init(loadWebConfigFile: false);
    client = await prepareTestClient(loggedIn: true);
    for (var i = 0; i < 200 && client.prevBatch == null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    client.backgroundSync = false;
    // As configured in ClientManager: the request is a room-preview event.
    client.roomPreviewLastEvents.add(contactRequestEventType);
    // Accept marks the room as a DM (m.direct account data PUT).
    ((client.httpClient as TimeoutHttpClient).inner as FakeMatrixApi)
            .api['PUT']!['/client/v3/user/${Uri.encodeComponent(client.userID!)}/account_data/m.direct'] =
        (_) => <String, Object?>{};
    await client.handleSync(
      SyncUpdate(
        nextBatch: 'gate',
        rooms: RoomsUpdate(
          join: {
            _roomId: JoinedRoomUpdate(
              timeline: TimelineUpdate(
                events: [
                  MatrixEvent(
                    type: contactRequestEventType,
                    content: <String, Object?>{
                      'request_id': 5,
                      'requester_matrix_id': _requester,
                      'requester_display_name': 'Stranger',
                      'target_matrix_id': client.userID,
                      'status': 'pending',
                    },
                    senderId: _requester,
                    eventId: r'$gate-request',
                    originServerTs: DateTime(2026, 9, 29),
                  ),
                ],
              ),
            ),
          },
        ),
      ),
    );
  });

  setUp(mockSecureStorage);

  testWidgets('composer is hidden until the request is accepted', (
    tester,
  ) async {
    // The timeline and the Accept side effects hit the (real-async) test
    // database, so alternate real time with frames.
    Future<void> settle() async {
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    var accepted = false;
    final posts = <String>[];
    TrustworkApiService.instance.dio.httpClientAdapter = MockAdapter((
      options,
    ) async {
      if (options.method == 'POST') {
        posts.add(options.path);
        accepted = true;
        return jsonBody(200, <String, dynamic>{
          'matrix_user_id': _requester,
          'display_name': 'Stranger',
        });
      }
      if (options.path.endsWith('/contacts') && accepted) {
        // Lands after every other effect of Accept has settled, so only the
        // contacts-cache signal can bring the composer back.
        await Future<void>.delayed(const Duration(seconds: 10));
        return jsonBody(200, <Map<String, Object?>>[
          {'matrix_user_id': _requester, 'display_name': 'Stranger'},
        ]);
      }
      return jsonBody(200, <Object>[]);
    });

    final room = client.getRoomById(_roomId)!;
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await tester.runAsync(SharedPreferences.getInstance);
    final state = _SingleAccountMatrixState(client: client, store: prefs)
      ..contactsCache.loadFromStore(prefs!);
    expect(pendingIncomingContactRequest(room, state.contactsCache), isNotNull);

    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => ChatPageWithRoom(room: room),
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
    await settle();

    final controller = tester.state<ChatController>(
      find.byType(ChatPageWithRoom),
    );
    expect(room.canSendDefaultMessages, isTrue);
    expect(controller.canSendMessages, isFalse);
    expect(find.byType(ChatInputRow), findsNothing);
    expect(find.text('Accept'), findsOneWidget);
    // Plan 18: the header flags the requester as unknown, on the TopFade bar.
    expect(find.text('(unknown)'), findsOneWidget);
    final appBar = tester.widget<AppBar>(find.byType(AppBar));
    expect(
      appBar.backgroundColor,
      TopFade.colorFor(TrustworkTokens.of(tester.element(find.byType(AppBar)))),
    );

    await tester.tap(find.text('Accept'));
    await settle();
    await settle();
    expect(posts, ['/contacts/requests/5/accept']);
    expect(find.text('You accepted this request.'), findsOneWidget);
    // The contacts refresh is still in flight: the requester isn't a
    // contact yet, so the room stays locked.
    expect(find.byType(ChatInputRow), findsNothing);

    // Only the contacts response lands now (no real-async window for any
    // other update): the cache's revision signal alone rebuilds the page.
    await tester.pump(const Duration(seconds: 10));
    await tester.pump();
    expect(controller.canSendMessages, isTrue);
    expect(find.byType(ChatInputRow), findsOneWidget);
    // The same signal clears the header's unknown flag.
    expect(find.text('(unknown)'), findsNothing);

    // Let the room-state rate limiter's timer run out before teardown.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });
}

/// [TestMatrixState] is detached (no `widget`), so answer the account-bundle
/// questions the composer asks as a single-account session would.
class _SingleAccountMatrixState extends TestMatrixState {
  _SingleAccountMatrixState({super.client, super.store});

  @override
  bool get isMultiAccount => false;

  @override
  bool get hasComplexBundles => false;

  @override
  List<Client?>? get currentBundle => [client];
}
