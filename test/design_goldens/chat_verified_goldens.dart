import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:matrix/matrix.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/chat/chat.dart';
import 'package:fluffychat/pages/chat/chat_input_row.dart';
import 'package:fluffychat/utils/contact_request_room_title.dart';
import 'package:fluffychat/utils/contacts/contacts_cache.dart';
import 'package:fluffychat/utils/voip_plugin.dart';
import 'package:fluffychat/widgets/matrix.dart';
import '../utils/test_client.dart';
import '../utils/trustwork_test_helpers.dart';

const _frame = Size(393, 852);

/// The frames' nav bar starts under a 43pt status bar; the home indicator
/// inset is 34pt.
const _topInset = 43.0;
const _bottomInset = 34.0;

const _roomId = '!1234:fakeServer.notExisting';
const _partner = '@orel:server';

const _incoming =
    'Mnohem pravděpodobnější je věřit tomu, že „jdeme polskou cestou“, jak '
    'oznámil premiér a pán financí v jednom. Zde je třeba ocenit '
    'jeho odvahu: od sametové revoluce je to totiž poprvé, kdy vrcholný '
    'politik říká, že bychom měli dohnat chudší a méně vyspělou zemi; '
    'doposud jsme se snažili dohánět ty bohatší.';
const _outgoingRead =
    'Ale i jeho upřímnost – protože v každém případě to '
    'pro veřejné finance znamená směr ke stejným či ještě vyšším '
    'deficitům.';
const _outgoingUnread =
    'Pokud to způsobí konflikt se závazky odsouhlasenými evropskými '
    'partnery letos, pak tím hůř pro takové závazky. Koneckonců '
    'Komise už není takový vlčák jako dřív a v Letenské '
    'se asi víc bojí Úřadu vlády než Bruselu a možné trestné lavice '
    'za nadměrný deficit.';

/// CHAT_verified-6: the caption of the outgoing image (405:2936).
const chatVerifiedImageCaption =
    'Asi by se sem měl dát dopsat i nějaký text jak tak bývá zvykem';

const _photoPath = 'test/design_goldens/assets/chat_photo.jpg';
const _photoMxc = 'mxc://server/chat-photo';

/// Signs in a fake client with the CHAT_verified DM (Thursday 23 Oct 2025):
/// one long incoming message (18:56) and two own messages (18:57, read;
/// 18:59, not read), plus
/// - [typing]: the contact typing (the first frame).
/// - [imageMessage]: an own image with [chatVerifiedImageCaption] (18:59, not
///   read), downloaded from a stand-in photo in `assets/`.
///
/// Typing notifications are off, so no typing timers outlive the page. Call
/// from `setUpAll`.
Future<Client> prepareChatVerifiedClient({
  bool typing = false,
  bool imageMessage = false,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    // No typing timers left running when the page is torn down.
    AppSettings.sendTypingNotifications.key: false,
    // The frames are drawn at the design's text size.
    AppSettings.fontSizeFactor.key: 1.0,
  });
  await AppSettings.init(loadWebConfigFile: false);
  final client = await prepareTestClient(loggedIn: true);
  for (var i = 0; i < 200 && client.prevBatch == null; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  client.backgroundSync = false;
  final photo = File(_photoPath).readAsBytesSync();
  if (imageMessage) {
    final http = client.httpClient as TimeoutHttpClient;
    http.inner = _MediaClient(http.inner, photo);
  }
  final ownId = client.userID!;
  client.accountData['m.direct'] = BasicEvent(
    type: 'm.direct',
    content: {
      _partner: [_roomId],
    },
  );

  MatrixEvent message(String id, String sender, String body, int minute) =>
      MatrixEvent(
        type: EventTypes.Message,
        content: <String, Object?>{'msgtype': 'm.text', 'body': body},
        senderId: sender,
        eventId: id,
        originServerTs: DateTime(2025, 10, 23, 18, minute),
      );

  MatrixEvent member(String userId, String name) => MatrixEvent(
    type: EventTypes.RoomMember,
    content: <String, Object?>{'membership': 'join', 'displayname': name},
    senderId: userId,
    stateKey: userId,
    eventId: '\$member-$name',
    originServerTs: DateTime(2025, 10, 23, 18),
  );

  await client.handleSync(
    SyncUpdate(
      nextBatch: 'verified',
      rooms: RoomsUpdate(
        join: {
          _roomId: JoinedRoomUpdate(
            summary: RoomSummary.fromJson({
              'm.joined_member_count': 2,
              'm.invited_member_count': 0,
              'm.heroes': [_partner],
            }),
            state: [member(ownId, 'Me'), member(_partner, 'Silný Orel')],
            timeline: TimelineUpdate(
              limited: false,
              events: [
                message(r'$in', _partner, _incoming, 56),
                message(r'$out-read', ownId, _outgoingRead, 57),
                message(r'$out-unread', ownId, _outgoingUnread, 59),
                if (imageMessage)
                  MatrixEvent(
                    type: EventTypes.Message,
                    content: <String, Object?>{
                      'msgtype': MessageTypes.Image,
                      'body': chatVerifiedImageCaption,
                      'filename': 'foto.jpg',
                      'url': _photoMxc,
                      'info': <String, Object?>{
                        'mimetype': 'image/jpeg',
                        'size': photo.length,
                        'w': 410,
                        'h': 410,
                      },
                    },
                    senderId: ownId,
                    eventId: r'$out-image',
                    originServerTs: DateTime(2025, 10, 23, 18, 59, 30),
                  ),
              ],
            ),
            ephemeral: [
              BasicEvent(
                type: 'm.receipt',
                content: {
                  r'$out-read': {
                    'm.read': {
                      _partner: {
                        'ts': DateTime(
                          2025,
                          10,
                          23,
                          18,
                          58,
                        ).millisecondsSinceEpoch,
                      },
                    },
                  },
                },
              ),
              if (typing)
                BasicEvent(
                  type: 'm.typing',
                  content: {
                    'user_ids': [_partner],
                  },
                ),
            ],
          ),
        },
      ),
    ),
  );
  // The fake homeserver's other rooms are unread or invites; the frames show
  // no unread badge on the back arrow.
  client.rooms.removeWhere((r) => r.id != _roomId);
  return client;
}

/// The CHAT_unknown requester (the frame's "John Doe").
const chatUnknownRequester = '@john:server';

/// Signs in a fake client with the CHAT_unknown room (plan 21): the target's
/// view of an incoming contact request from "John Doe" (Thursday 23 Oct
/// 2025, 18:56) whose initial message is the frame's incoming text. The room
/// isn't in m.direct and John isn't a contact, as before any accept. Call
/// from `setUpAll`.
Future<Client> prepareChatUnknownClient() async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    AppSettings.sendTypingNotifications.key: false,
    AppSettings.fontSizeFactor.key: 1.0,
  });
  await AppSettings.init(loadWebConfigFile: false);
  final client = await prepareTestClient(loggedIn: true);
  for (var i = 0; i < 200 && client.prevBatch == null; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  client.backgroundSync = false;
  // As configured in ClientManager: the request is a room-preview event.
  client.roomPreviewLastEvents.add(contactRequestEventType);
  final ownId = client.userID!;

  // Matrix profiles are blank in request rooms; the name comes from the
  // request card.
  MatrixEvent member(String userId) => MatrixEvent(
    type: EventTypes.RoomMember,
    content: <String, Object?>{'membership': 'join'},
    senderId: userId,
    stateKey: userId,
    eventId: '\$member-$userId',
    originServerTs: DateTime(2025, 10, 23, 18),
  );

  await client.handleSync(
    SyncUpdate(
      nextBatch: 'unknown',
      rooms: RoomsUpdate(
        join: {
          _roomId: JoinedRoomUpdate(
            summary: RoomSummary.fromJson({
              'm.joined_member_count': 2,
              'm.invited_member_count': 0,
              'm.heroes': [chatUnknownRequester],
            }),
            state: [member(ownId), member(chatUnknownRequester)],
            timeline: TimelineUpdate(
              limited: false,
              events: [
                MatrixEvent(
                  type: contactRequestEventType,
                  content: <String, Object?>{
                    'request_id': 21,
                    'requester_matrix_id': chatUnknownRequester,
                    'requester_display_name': 'John Doe',
                    'target_matrix_id': ownId,
                    'status': 'pending',
                    'initial_message': _incoming,
                  },
                  senderId: chatUnknownRequester,
                  eventId: r'$request',
                  originServerTs: DateTime(2025, 10, 23, 18, 56),
                ),
              ],
            ),
          ),
        },
      ),
    ),
  );
  client.rooms.removeWhere((r) => r.id != _roomId);
  return client;
}

/// Pumps a few frames, letting real async work (database, http) run between
/// them.
Future<void> settleChatPage(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Pumps the real [ChatPageWithRoom] for the CHAT_verified room of [client]
/// in the 393×852 frame (43pt top and 34pt bottom insets), with the contact
/// in the contacts cache ([contacts] replaces it; CHAT_unknown passes none).
/// [frozenTickers] keeps the typing dots on the baseline, as drawn.
///
/// With [backToCalls] set, the chat is pushed at `/rooms/chat` over a
/// "Chat list" page, with a "Calls" page at `/calls`, as opened from the
/// Calls tab (true) or the chat list (false).
Future<void> pumpChatVerifiedPage(
  WidgetTester tester,
  Client client, {
  bool? backToCalls,
  bool frozenTickers = false,
  Brightness brightness = Brightness.dark,
  Map<String, String> contacts = const {_partner: 'Silný Orel'},
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    ContactsCache.storageKey: jsonEncode(contacts),
  });
  final prefs = await tester.runAsync(SharedPreferences.getInstance);
  final state = _SingleAccountMatrixState(client: client, store: prefs)
    ..contactsCache.loadFromStore(prefs!)
    // A VoIP-capable session, so the header shows the call action where the
    // room allows one (never placed in a golden).
    ..voipPlugin = _NoCallsVoipPlugin();
  final room = client.getRoomById(_roomId)!;

  tester.view.physicalSize = _frame * 2;
  tester.view.devicePixelRatio = 2;
  tester.view.padding = const FakeViewPadding(
    top: _topInset * 2,
    bottom: _bottomInset * 2,
  );
  addTearDown(tester.view.reset);

  final router = backToCalls == null
      ? GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (context, _) => ChatPageWithRoom(room: room),
            ),
          ],
        )
      : GoRouter(
          initialLocation: '/rooms/chat',
          routes: [
            GoRoute(
              path: '/rooms',
              builder: (context, _) => const Text('Chat list'),
              routes: [
                GoRoute(
                  path: 'chat',
                  builder: (context, _) =>
                      ChatPageWithRoom(room: room, backToCalls: backToCalls),
                ),
              ],
            ),
            GoRoute(
              path: '/calls',
              builder: (context, _) => const Text('Calls'),
            ),
          ],
        );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    TickerMode(
      enabled: !frozenTickers,
      child: Builder(
        builder: (context) => MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: FluffyThemes.buildTheme(context, brightness),
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          routerConfig: router,
          builder: (context, child) =>
              Provider<MatrixState>.value(value: state, child: child!),
        ),
      ),
    ),
  );
  await settleChatPage(tester);
}

/// Replaces the page and lets the room-state rate limiter's and draft timers
/// run out before teardown.
Future<void> disposeChatPage(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 2));
}

/// The CHAT_verified goldens (plans 19 and 20): the real [ChatPageWithRoom]
/// for the room of [prepareChatVerifiedClient], then
/// - [composerText]: typed into the composer, then unfocused so no cursor
///   blinks (the frames draw none).
/// - [openTray]: "+" tapped.
/// - [arrange]: last, before [verify] and the golden (the voice-recording
///   frames put the view model into recording or paused here).
///
/// The composer renders its phone layout ([ChatInputRow.debugIsMobile]):
/// camera and microphone show on the desktop test host too.
void chatVerifiedGoldenTest({
  required String slug,
  bool typing = false,
  bool imageMessage = false,
  String? composerText,
  bool openTray = false,
  bool frozenTickers = false,
  Future<void> Function(WidgetTester tester)? arrange,
  Future<void> Function(WidgetTester tester)? verify,
}) {
  late Client client;

  setUpAll(() async {
    client = await prepareChatVerifiedClient(
      typing: typing,
      imageMessage: imageMessage,
    );
  });

  setUp(() {
    mockSecureStorage();
    ChatInputRow.debugIsMobile = true;
  });
  tearDown(() => ChatInputRow.debugIsMobile = null);

  testWidgets(slug, (tester) async {
    await pumpChatVerifiedPage(tester, client, frozenTickers: frozenTickers);

    if (imageMessage) {
      // Decode the downloaded photo outside the fake clock.
      for (final element in find.byType(Image).evaluate()) {
        final image = element.widget as Image;
        await tester.runAsync(() => precacheImage(image.image, element));
      }
      await settleChatPage(tester);
    }
    if (composerText != null) {
      await tester.enterText(find.byType(TextField), composerText);
      await settleChatPage(tester);
    }
    // The desktop host autofocuses the field; the frames show no cursor.
    FocusManager.instance.primaryFocus?.unfocus();
    await settleChatPage(tester);
    if (openTray) {
      await tester.tap(find.byTooltip('Attach'));
      await settleChatPage(tester);
      // Let the tap's ink ripple fade out.
      await tester.pump(const Duration(seconds: 2));
    }

    await arrange?.call(tester);

    await verify?.call(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$slug.png'),
    );

    await disposeChatPage(tester);
  });
}

/// Serves [bytes] for every media download or thumbnail, and passes the
/// rest to the fake homeserver.
class _MediaClient extends http.BaseClient {
  final http.Client inner;
  final List<int> bytes;

  _MediaClient(this.inner, this.bytes);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final path = request.url.path;
    if (path.contains('/media/') &&
        (path.contains('/download/') || path.contains('/thumbnail/'))) {
      return http.StreamedResponse(
        Stream.value(bytes),
        200,
        headers: {'content-type': 'image/jpeg'},
      );
    }
    return inner.send(request);
  }
}

/// Stands in for [MatrixState.voipPlugin]: the chat header only checks that
/// one exists.
class _NoCallsVoipPlugin extends Fake implements VoipPlugin {}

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
