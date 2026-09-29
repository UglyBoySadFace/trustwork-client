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
import 'package:fluffychat/pages/chat/chat.dart';
import 'package:fluffychat/pages/chat/events/bubble_meta.dart';
import 'package:fluffychat/pages/chat/events/bubble_tail.dart';
import 'package:fluffychat/pages/chat/events/chat_bubble.dart';
import 'package:fluffychat/pages/chat/events/day_divider.dart';
import 'package:fluffychat/pages/chat/seen_by_row.dart';
import 'package:fluffychat/utils/contacts/contacts_cache.dart';
import 'package:fluffychat/widgets/matrix.dart';
import '../utils/test_client.dart';
import '../utils/trustwork_test_helpers.dart';

const _frame = Size(393, 852);

/// The frame's nav bar starts under a 43pt status bar.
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

/// CHAT_verified (375:2896): a DM with an accepted contact on Thursday
/// 23 Oct 2025. One long incoming message (18:56), two own messages (18:57,
/// read; 18:59, not read) and the contact typing. The real [ChatPageWithRoom]
/// renders it, header (plan 18) and composer included.
///
/// Expected differences from the design PNG:
/// - no status bar, and no iOS keyboard (system UI; the design shows the
///   keyboard open, which is why it has no composer). The FluffyChat composer
///   (plan 20) shows instead, and the reversed timeline hugs it, so the
///   bubbles sit lower than in the frame.
/// - the 18:57 bubble has no tail: only the last bubble of a same-sender
///   group gets one (plan 19 step 2); the frame draws a tail on both.
/// - `en` locale: "Thu 23. 10." and 12-hour times ("6:56 PM") instead of
///   "Čtv. 23. 10." and "18.56".
/// - header differences listed in plan 18 (initials instead of the photo,
///   68pt nav bar).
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
  });

  setUp(mockSecureStorage);

  testWidgets('tw-on-v0--chat-verified', (tester) async {
    Future<void> settle() async {
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    SharedPreferences.setMockInitialValues(<String, Object>{
      ContactsCache.storageKey: jsonEncode({_partner: 'Silný Orel'}),
    });
    final prefs = await tester.runAsync(SharedPreferences.getInstance);
    final state = _SingleAccountMatrixState(client: client, store: prefs)
      ..contactsCache.loadFromStore(prefs!);
    final room = client.getRoomById(_roomId)!;

    tester.view.physicalSize = _frame * 2;
    tester.view.devicePixelRatio = 2;
    tester.view.padding = const FakeViewPadding(
      top: _topInset * 2,
      bottom: _bottomInset * 2,
    );
    addTearDown(tester.view.reset);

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
      // Frozen tickers: the typing dots rest on the baseline, as drawn.
      TickerMode(
        enabled: false,
        child: Builder(
          builder: (context) => MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: FluffyThemes.buildTheme(context, Brightness.dark),
            localizationsDelegates: L10n.localizationsDelegates,
            supportedLocales: L10n.supportedLocales,
            routerConfig: router,
            builder: (context, child) =>
                Provider<MatrixState>.value(value: state, child: child!),
          ),
        ),
      ),
    );
    await settle();

    // One divider for the day, blue incoming, navy own bubbles.
    expect(find.byType(DayDivider), findsOneWidget);
    expect(find.text('Thu 23. 10.'), findsOneWidget);
    final tones = tester
        .widgetList<ChatBubble>(find.byType(ChatBubble))
        .map((b) => (b.tone, b.tail))
        .toList();
    // Tree order follows the reversed list: typing footer, then newest first.
    expect(tones, [
      (BubbleTone.contact, true),
      (BubbleTone.own, true),
      (BubbleTone.own, false),
      (BubbleTone.contact, true),
    ]);
    expect(find.byType(BubbleTail), findsNWidgets(3));
    final deliveries = tester
        .widgetList<BubbleMeta>(find.byType(BubbleMeta))
        .map((m) => m.delivery)
        .toList();
    expect(deliveries, [
      BubbleDelivery.sent,
      BubbleDelivery.read,
      BubbleDelivery.none,
    ]);
    // A DM: the ticks carry the read state, no seen-by avatars.
    expect(find.byType(SeenByRow), findsNothing);
    expect(find.text('●'), findsNWidgets(3));

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/tw-on-v0--chat-verified.png'),
    );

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
