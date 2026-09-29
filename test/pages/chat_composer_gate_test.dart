import 'dart:convert';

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
import 'package:fluffychat/pages/chat/encryption_button.dart';
import 'package:fluffychat/pages/chat/events/contact_request_bubble.dart';
import 'package:fluffychat/pages/chat/pending_request_action_bar.dart';
import 'package:fluffychat/pages/chat_details/chat_details.dart';
import 'package:fluffychat/utils/contact_request_room_title.dart';
import 'package:fluffychat/utils/contacts/contacts_cache.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/trustwork/top_fade.dart';
import '../utils/test_client.dart';
import '../utils/trustwork_test_helpers.dart';

// FakeMatrixApi accepts arbitrary send PUTs for this room ID, which the accept
// flow needs (the com.trustwork.contact_accepted event).
const _roomId = '!1234:fakeServer.notExisting';
const _requester = '@stranger:server';
// A second pending request room for the details page, so the accept flow
// below doesn't change it.
const _detailsRoomId = '!details:fakeServer.notExisting';

/// Gate P1: the target of an unaccepted incoming contact request gets no
/// composer, and gets one as soon as they accept, without leaving the room.
/// Plan 21: until then the slot holds the request's action bar, and the
/// header goes from "(unknown)" to "(Verified)".
/// Verify 2026-09-29 A1: until then they can't rename the room, edit its
/// topic, pin events or toggle encryption either (we created the room, so
/// the server would let us).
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
    MatrixEvent request(int id, String eventId) => MatrixEvent(
      type: contactRequestEventType,
      content: <String, Object?>{
        'request_id': id,
        'requester_matrix_id': _requester,
        'requester_display_name': 'Stranger',
        'target_matrix_id': client.userID,
        'status': 'pending',
      },
      senderId: _requester,
      eventId: eventId,
      originServerTs: DateTime(2026, 9, 29),
    );
    await client.handleSync(
      SyncUpdate(
        nextBatch: 'gate',
        rooms: RoomsUpdate(
          join: {
            _roomId: JoinedRoomUpdate(
              timeline: TimelineUpdate(events: [request(5, r'$gate-request')]),
            ),
            _detailsRoomId: JoinedRoomUpdate(
              timeline: TimelineUpdate(
                events: [request(6, r'$details-request')],
              ),
            ),
          },
        ),
      ),
    );
  });

  setUp(() {
    mockSecureStorage();
    ContactRequestActions.reset();
  });

  testWidgets('no rename or topic edit in the details before accepting', (
    tester,
  ) async {
    final room = client.getRoomById(_detailsRoomId)!;
    // No power levels in the room: the server would take any state event
    // from us, so only the request gate hides the controls.
    expect(room.canChangeStateEvent(EventTypes.RoomName), isTrue);
    expect(room.canChangeStateEvent(EventTypes.RoomTopic), isTrue);
    expect(room.isDirectChat, isFalse);

    Future<ChatDetailsController> pumpDetails(
      Map<String, String> contacts,
    ) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        ContactsCache.storageKey: jsonEncode(contacts),
      });
      final prefs = await tester.runAsync(SharedPreferences.getInstance);
      final state = _SingleAccountMatrixState(client: client, store: prefs)
        ..contactsCache.loadFromStore(prefs!);
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => const ChatDetails(roomId: _detailsRoomId),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        Builder(
          builder: (context) => MaterialApp.router(
            key: UniqueKey(),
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
      return tester.state<ChatDetailsController>(find.byType(ChatDetails));
    }

    // Pending: the name only copies, and there is no topic section (the
    // room has no topic yet).
    final details = await pumpDetails({});
    expect(find.text('Stranger'), findsOneWidget);
    expect(find.byIcon(Icons.edit_outlined), findsNothing);
    expect(find.byIcon(Icons.copy_outlined), findsOneWidget);
    expect(find.text('Chat description'), findsNothing);
    expect(find.byTooltip('Set chat description'), findsNothing);
    // The actions refuse too, without opening their input dialog.
    details.setDisplaynameAction();
    details.setTopicAction();
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(find.text('Change the name of the group'), findsNothing);

    // Control: once the requester is a contact, both come back.
    await pumpDetails({_requester: 'Stranger'});
    expect(find.byIcon(Icons.copy_outlined), findsNothing);
    expect(find.byIcon(Icons.edit_outlined), findsNWidgets(2));
    expect(find.text('Chat description'), findsOneWidget);
    expect(find.byTooltip('Set chat description'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('the request bar holds the slot until the request is accepted', (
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
    // Plan 21: the request's actions take the composer slot; the card in
    // the timeline has none of its own.
    final bar = find.byType(PendingRequestActionBar);
    expect(bar, findsOneWidget);
    for (final label in ['Accept', 'Decline', 'Block', 'Request more info']) {
      expect(
        find.descendant(of: bar, matching: find.text(label)),
        findsOneWidget,
      );
    }
    expect(find.text('Accept'), findsOneWidget);
    expect(find.text('Stranger wants to connect'), findsOneWidget);
    // A1: no encryption toggle in the header, and the request can't be
    // pinned, though the power levels would allow both.
    expect(room.canChangeStateEvent(EventTypes.Encryption), isTrue);
    expect(room.canChangeStateEvent(EventTypes.RoomPinnedEvents), isTrue);
    expect(find.byType(EncryptionButton), findsNothing);
    final requestEvent = controller.timeline!.events.singleWhere(
      (e) => e.eventId == r'$gate-request',
    );
    controller.onSelectMessage(requestEvent);
    await tester.pump();
    expect(controller.canPinSelectedEvents, isFalse);
    controller.clearSelectedEvents();
    await tester.pump();
    // Plan 18: the header flags the requester as unknown, on the TopFade bar.
    expect(find.text('(unknown)'), findsOneWidget);
    expect(find.text('(Verified)'), findsNothing);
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
    // The bar has nothing left to offer, but the contacts refresh is still
    // in flight: the requester isn't a contact yet, so the room stays
    // locked.
    expect(find.text('Accept'), findsNothing);
    expect(find.byType(ChatInputRow), findsNothing);

    // Only the contacts response lands now (no real-async window for any
    // other update): the cache's revision signal alone rebuilds the page.
    await tester.pump(const Duration(seconds: 10));
    await tester.pump();
    expect(controller.canSendMessages, isTrue);
    expect(find.byType(ChatInputRow), findsOneWidget);
    expect(find.byType(PendingRequestActionBar), findsNothing);
    // A1: the header toggle and pinning are back.
    expect(find.byType(EncryptionButton), findsOneWidget);
    controller.onSelectMessage(requestEvent);
    await tester.pump();
    expect(controller.canPinSelectedEvents, isTrue);
    controller.clearSelectedEvents();
    await tester.pump();
    // The same signal clears the header's unknown flag, and the card keeps
    // the outcome as history.
    expect(find.text('(unknown)'), findsNothing);
    expect(find.text('You accepted this request.'), findsOneWidget);

    // Accept put the room into m.direct; once that syncs back, the header
    // reads "(Verified)", still in the same room.
    expect(find.text('(Verified)'), findsNothing);
    await tester.runAsync(
      () => client.handleSync(
        SyncUpdate(
          nextBatch: 'gate-direct',
          accountData: [
            BasicEvent(
              type: 'm.direct',
              content: {
                _requester: [_roomId],
              },
            ),
          ],
        ),
      ),
    );
    await tester.pump();
    expect(room.directChatMatrixID, _requester);
    expect(find.text('(Verified)'), findsOneWidget);
    expect(find.byType(ChatInputRow), findsOneWidget);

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
