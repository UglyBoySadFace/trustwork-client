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
import 'package:fluffychat/pages/chat/chat.dart';
import 'package:fluffychat/pages/chat/events/contact_request_bubble.dart';
import 'package:fluffychat/pages/chat_access_settings/chat_access_settings_controller.dart';
import 'package:fluffychat/pages/chat_details/chat_details.dart';
import 'package:fluffychat/pages/chat_permissions_settings/chat_permissions_settings.dart';
import 'package:fluffychat/pages/chat_permissions_settings/permission_list_tile.dart';
import 'package:fluffychat/pages/settings_emotes/settings_emotes.dart';
import 'package:fluffychat/utils/contact_request_room_title.dart';
import 'package:fluffychat/utils/contacts/contacts_cache.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/member_actions_popup_menu_button.dart';
import '../utils/test_client.dart';
import '../utils/trustwork_test_helpers.dart';

const _roomId = '!lock:fakeServer.notExisting';
const _requester = '@stranger:server';
const _requestId = r'$lock-request';

/// Verify 2026-09-29 B0 (gate P1): before accepting an incoming contact
/// request, its target (the room creator, with unlimited power) can't change
/// the room avatar, emote packs, access and visibility, permissions or a
/// member's power level, and can't unpin. Each page is pumped pending, then
/// with the requester known as a contact (the control).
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
    client.roomPreviewLastEvents.add(contactRequestEventType);
    final me = client.userID!;
    final ts = DateTime(2026, 9, 29);
    MatrixEvent state(
      String type,
      Map<String, Object?> content, {
      String stateKey = '',
      String? sender,
    }) => MatrixEvent(
      type: type,
      content: content,
      senderId: sender ?? me,
      stateKey: stateKey,
      eventId: '\$lock-$type-$stateKey',
      originServerTs: ts,
    );
    await client.handleSync(
      SyncUpdate(
        nextBatch: 'lock',
        rooms: RoomsUpdate(
          join: {
            _roomId: JoinedRoomUpdate(
              state: [
                state(EventTypes.RoomCreate, {
                  'creator': me,
                  'room_version': '10',
                }),
                state(EventTypes.RoomMember, {
                  'membership': 'join',
                }, stateKey: me),
                state(
                  EventTypes.RoomMember,
                  {'membership': 'join', 'displayname': 'Stranger'},
                  stateKey: _requester,
                  sender: _requester,
                ),
                // The middleware's locked levels, with us (the creator) at
                // 100: the server would take any of these changes from us.
                state(EventTypes.RoomPowerLevels, {
                  'users': {me: 100},
                  'users_default': 0,
                  'events_default': 50,
                  'state_default': 50,
                  'events': {
                    EventTypes.Message: 50,
                    EventTypes.RoomPowerLevels: 100,
                  },
                  'invite': 100,
                  'kick': 100,
                  'ban': 100,
                  'redact': 50,
                }),
                state(EventTypes.RoomJoinRules, {'join_rule': 'invite'}),
                state(EventTypes.RoomPinnedEvents, {
                  'pinned': [_requestId],
                }),
              ],
              timeline: TimelineUpdate(
                events: [
                  MatrixEvent(
                    type: contactRequestEventType,
                    content: <String, Object?>{
                      'request_id': 7,
                      'requester_matrix_id': _requester,
                      'requester_display_name': 'Stranger',
                      'target_matrix_id': me,
                      'status': 'pending',
                    },
                    senderId: _requester,
                    eventId: _requestId,
                    originServerTs: ts,
                  ),
                ],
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
    TrustworkApiService.instance.dio.httpClientAdapter = MockAdapter(
      (_) async => jsonBody(200, <Object>[]),
    );
  });

  Room room() => client.getRoomById(_roomId)!;

  /// Matrix API calls whose path contains any of [fragments].
  int calls(List<String> fragments) => FakeMatrixApi.calledEndpoints.entries
      .where((e) => fragments.any(e.key.contains))
      .fold(0, (n, e) => n + e.value.length);

  Future<_SingleAccountMatrixState> matrixState(
    WidgetTester tester, {
    required bool contact,
  }) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      ContactsCache.storageKey: jsonEncode(
        contact ? {_requester: 'Stranger'} : <String, String>{},
      ),
    });
    final prefs = await tester.runAsync(SharedPreferences.getInstance);
    return _SingleAccountMatrixState(client: client, store: prefs)
      ..contactsCache.loadFromStore(prefs!);
  }

  Future<void> pumpRoute(
    WidgetTester tester,
    MatrixState state,
    String location,
  ) async {
    final router = GoRouter(
      initialLocation: location,
      routes: [
        GoRoute(
          path: '/details',
          builder: (_, _) => const ChatDetails(roomId: _roomId),
        ),
        GoRoute(
          path: '/access',
          builder: (_, _) => const ChatAccessSettings(roomId: _roomId),
        ),
        GoRoute(
          path: '/rooms/:roomid/permissions',
          builder: (_, _) => const ChatPermissionsSettings(),
        ),
        GoRoute(
          path: '/member',
          builder: (_, _) => Scaffold(
            body: Center(
              child: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showMemberActionsPopupMenu(
                    context: context,
                    user: room().unsafeGetUserFromMemoryOrFallback(_requester),
                  ),
                  child: const Text('member'),
                ),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/emotes',
          builder: (_, _) => const EmotesSettings(roomId: _roomId),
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
  }

  Future<void> tearDownPage(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  }

  test('the room is a pending request we could otherwise change', () {
    final pending = pendingIncomingContactRequest(room(), ContactsCache());
    expect(pending?.eventId, _requestId);
    for (final type in [
      EventTypes.RoomAvatar,
      EventTypes.RoomPowerLevels,
      EventTypes.RoomJoinRules,
      EventTypes.HistoryVisibility,
      EventTypes.RoomPinnedEvents,
      EventTypes.RoomTombstone,
      'im.ponies.room_emotes',
    ]) {
      expect(room().canChangeStateEvent(type), isTrue, reason: type);
    }
    expect(room().isDirectChat, isFalse);
  });

  testWidgets('details: no avatar edit while pending', (tester) async {
    await pumpRoute(
      tester,
      await matrixState(tester, contact: false),
      '/details',
    );
    expect(find.byIcon(Icons.camera_alt_outlined), findsNothing);
    final details = tester.state<ChatDetailsController>(
      find.byType(ChatDetails),
    );
    // Returns before offering a source (the only desktop source would open
    // the file picker straight away).
    details.setAvatarAction();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Edit room avatar'), findsNothing);
    expect(find.byType(Dialog), findsNothing);
    await tearDownPage(tester);

    // Control: once the requester is a contact, the camera is back.
    await pumpRoute(
      tester,
      await matrixState(tester, contact: true),
      '/details',
    );
    expect(find.byIcon(Icons.camera_alt_outlined), findsOneWidget);
    await tearDownPage(tester);
  });

  testWidgets('member menu: no power level change while pending', (
    tester,
  ) async {
    PopupMenuItem<Object?> roleItem() => tester.widget(
      find.ancestor(
        of: find.text('Chat permissions'),
        matching: find.byWidgetPredicate((w) => w is PopupMenuItem),
      ),
    );

    for (final contact in [false, true]) {
      await pumpRoute(
        tester,
        await matrixState(tester, contact: contact),
        '/member',
      );
      await tester.tap(find.text('member'));
      await tester.pumpAndSettle();
      // Raising the requester's level would unlock their messaging.
      expect(roleItem().enabled, contact, reason: 'contact: $contact');
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      await tearDownPage(tester);
    }
    // The menu's avatar asks for presence; let its timer run out.
    await tester.pump(const Duration(minutes: 1));
  });

  testWidgets('access and visibility is read-only while pending', (
    tester,
  ) async {
    const writes = [
      '/state/m.room.join_rules',
      '/state/m.room.history_visibility',
      '/state/m.room.guest_access',
      '/state/m.room.canonical_alias',
      '/directory/',
      '/capabilities',
      '/upgrade',
    ];
    List<bool?> tilesEnabled() => [
      ...tester
          .widgetList<RadioListTile<JoinRules>>(
            find.byType(RadioListTile<JoinRules>),
          )
          .map((t) => t.enabled),
      ...tester
          .widgetList<RadioListTile<HistoryVisibility>>(
            find.byType(RadioListTile<HistoryVisibility>),
          )
          .map((t) => t.enabled),
    ];

    await pumpRoute(
      tester,
      await matrixState(tester, contact: false),
      '/access',
    );
    expect(tilesEnabled(), isNotEmpty);
    expect(tilesEnabled(), everyElement(isFalse));
    expect(find.byIcon(Icons.upgrade_outlined), findsNothing);
    final access = tester.state<ChatAccessSettingsController>(
      find.byType(ChatAccessSettings),
    );
    final before = calls(writes);
    access.setJoinRule(JoinRules.public);
    access.setHistoryVisibility(HistoryVisibility.worldReadable);
    access.setGuestAccess(GuestAccess.canJoin);
    access.setChatVisibilityOnDirectory(true);
    access.deleteAlias('#lock:fakeServer.notExisting');
    access.addAlias();
    access.updateRoomAction();
    await tester.pumpAndSettle();
    expect(calls(writes), before);
    expect(find.byType(Dialog), findsNothing);
    expect(tester.takeException(), isNull);
    await tearDownPage(tester);

    await pumpRoute(
      tester,
      await matrixState(tester, contact: true),
      '/access',
    );
    expect(tilesEnabled(), everyElement(isTrue));
    expect(find.byIcon(Icons.upgrade_outlined), findsOneWidget);
    await tearDownPage(tester);
  });

  testWidgets('permissions are read-only while pending', (tester) async {
    const writes = ['/state/m.room.power_levels'];
    final location = '/rooms/${Uri.encodeComponent(_roomId)}/permissions';
    List<bool> canEdit() => tester
        .widgetList<PermissionsListTile>(find.byType(PermissionsListTile))
        .map((t) => t.canEdit)
        .toList();

    await pumpRoute(
      tester,
      await matrixState(tester, contact: false),
      location,
    );
    expect(canEdit(), isNotEmpty);
    expect(canEdit(), everyElement(isFalse));
    final permissions = tester.state<ChatPermissionsSettingsController>(
      find.byType(ChatPermissionsSettings),
    );
    final before = calls(writes);
    permissions.editPowerLevel(
      tester.element(find.byType(ChatPermissionsSettings)),
      EventTypes.Message,
      50,
      newLevel: 0,
      category: 'events',
    );
    await tester.pumpAndSettle();
    expect(calls(writes), before);
    expect(find.text('No permission'), findsOneWidget);
    await tearDownPage(tester);

    await pumpRoute(tester, await matrixState(tester, contact: true), location);
    expect(canEdit(), everyElement(isTrue));
    await tearDownPage(tester);
  });

  testWidgets('room emotes are read-only while pending', (tester) async {
    await pumpRoute(
      tester,
      await matrixState(tester, contact: false),
      '/emotes',
    );
    final emotes = tester.state<EmotesSettingsController>(
      find.byType(EmotesSettings),
    );
    expect(emotes.readonly, isTrue);
    // No "new pack" chip (the pack chips stay, to browse).
    final newPack = find.widgetWithIcon(FilterChip, Icons.add_outlined);
    expect(newPack, findsNothing);
    emotes.createImagePack();
    emotes.importEmojiZip();
    emotes.createStickers();
    await tester.pumpAndSettle();
    expect(find.text('New sticker pack'), findsNothing);
    expect(find.byType(Dialog), findsNothing);
    expect(tester.takeException(), isNull);
    await tearDownPage(tester);

    await pumpRoute(
      tester,
      await matrixState(tester, contact: true),
      '/emotes',
    );
    expect(
      tester
          .state<EmotesSettingsController>(find.byType(EmotesSettings))
          .readonly,
      isFalse,
    );
    expect(find.widgetWithIcon(FilterChip, Icons.add_outlined), findsOneWidget);
    await tearDownPage(tester);
  });

  testWidgets('no unpinning while pending', (tester) async {
    Future<void> settle() async {
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    IconButton unpin() => tester.widget(
      find.ancestor(
        of: find.byIcon(Icons.push_pin),
        matching: find.byType(IconButton),
      ),
    );

    final state = await matrixState(tester, contact: false);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => ChatPageWithRoom(room: room()),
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
    expect(controller.pendingIncomingRequest, isNotNull);
    expect(find.byIcon(Icons.push_pin), findsOneWidget);
    expect(unpin().onPressed, isNull);
    // The action refuses too, before its confirmation dialog.
    controller.unpinEvent(_requestId);
    await tester.pump();
    expect(find.text('Unpin'), findsNothing);
    expect(find.byType(Dialog), findsNothing);

    // Control: the requester becomes a contact (the cache's revision
    // signal rebuilds the page) and unpinning is back.
    await state.store.setString(
      ContactsCache.storageKey,
      jsonEncode({_requester: 'Stranger'}),
    );
    state.contactsCache.loadFromStore(state.store);
    await tester.pump();
    expect(controller.pendingIncomingRequest, isNull);
    expect(unpin().onPressed, isNotNull);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });
}

/// [TestMatrixState] is detached (no `widget`), so answer the account-bundle
/// questions the pages ask as a single-account session would.
class _SingleAccountMatrixState extends TestMatrixState {
  _SingleAccountMatrixState({super.client, super.store});

  @override
  bool get isMultiAccount => false;

  @override
  bool get hasComplexBundles => false;

  @override
  List<Client?>? get currentBundle => [client];
}
