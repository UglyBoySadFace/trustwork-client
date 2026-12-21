import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/pages/chat/chat.dart';
import 'package:fluffychat/pages/chat/chat_app_bar_title.dart';
import 'package:fluffychat/utils/contact_request_room_title.dart';
import 'package:fluffychat/utils/contacts/contacts_cache.dart';
import 'package:fluffychat/utils/trustwork_identity.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/layouts/trustwork_background.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/trustwork/avatar_name_combo.dart';
import 'package:fluffychat/widgets/trustwork/top_fade.dart';
import 'package:fluffychat/widgets/trustwork/upper_navbar.dart';
import '../../design_goldens/golden_harness.dart';
import '../../utils/test_client.dart';
import '../../utils/trustwork_test_helpers.dart';

const _contact = '@orel:server';
const _stranger = '@stranger:server';

/// The chat header (plan 18): compact combo with "(Verified)" / orange
/// "(unknown)" (gate L6), in the app bar `ChatView` builds.
void main() {
  late Client client;
  late TestMatrixState matrix;
  var counter = 0;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      ContactsCache.storageKey: jsonEncode({_contact: 'Silný Orel'}),
    });
    final prefs = await SharedPreferences.getInstance();
    client = await prepareTestClient(loggedIn: true);
    for (var i = 0; i < 200 && client.prevBatch == null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    client.backgroundSync = false;
    matrix = TestMatrixState(client: client, store: prefs)
      ..contactsCache.loadFromStore(prefs);
  });

  setUp(ContactRequestEventIndex.reset);

  Room newRoom() => Room(id: '!header${counter++}:server', client: client);

  Event message(Room room) => Event(
    content: <String, dynamic>{'msgtype': 'm.text', 'body': 'Ahoj'},
    type: EventTypes.Message,
    eventId: '\$msg${counter++}',
    senderId: _contact,
    originServerTs: DateTime(2026, 10, 23),
    room: room,
  );

  Event request(Room room, {required String sender, required String target}) =>
      Event(
        content: <String, dynamic>{
          'request_id': 3,
          'requester_matrix_id': sender,
          'requester_display_name': 'John Doe',
          'target_matrix_id': target,
        },
        type: contactRequestEventType,
        eventId: '\$cr${counter++}',
        senderId: sender,
        originServerTs: DateTime(2026, 10, 23),
        room: room,
      );

  void directChat(String partner, Room room) {
    final previous = client.accountData['m.direct'];
    client.accountData['m.direct'] = BasicEvent(
      type: 'm.direct',
      content: {
        ...?previous?.content,
        partner: [room.id],
      },
    );
    addTearDown(() {
      if (previous == null) {
        client.accountData.remove('m.direct');
      } else {
        client.accountData['m.direct'] = previous;
      }
    });
  }

  /// [animate] false freezes tickers so an indeterminate sync spinner
  /// doesn't keep `pumpAndSettle` busy.
  Future<void> pumpHeader(
    WidgetTester tester,
    Room room, {
    bool animate = true,
  }) => pumpDesignFrame(
    tester,
    TickerMode(
      enabled: animate,
      child: Provider<MatrixState>.value(
        value: matrix,
        child: Builder(
          builder: (context) => Scaffold(
            appBar: UpperNavBar(
              variant: UpperNavBarVariant.sectionHead,
              backgroundColor: TopFade.colorFor(TrustworkTokens.of(context)),
              backButton: const Center(child: UpperNavBarBackButton()),
              titleSpacing: 0,
              leading: ChatAppBarTitle(_FakeChatController(room)),
              onCall: () {},
            ),
            body: const TrustworkBackground(),
          ),
        ),
      ),
    ),
    frame: const Size(393, 852),
  );

  TextStyle styleOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!;

  TrustworkTokens tokensOf(WidgetTester tester) =>
      TrustworkTokens.of(tester.element(find.byType(ChatAppBarTitle)));

  testWidgets('accepted contact: name and (Verified), no presence', (
    tester,
  ) async {
    final room = newRoom();
    room.lastEvent = message(room);
    directChat(_contact, room);
    await pumpHeader(tester, room);
    final tokens = tokensOf(tester);

    expect(styleOf(tester, 'Silný Orel').fontSize, tokens.nameList.fontSize);
    expect(styleOf(tester, 'Silný Orel').color, tokens.onSurfaceStrong);
    expect(
      styleOf(tester, '(Verified)').color,
      tokens.onSurfaceStrong.withValues(
        alpha: AvatarNameCombo.compactStatusAlpha,
      ),
    );
    final avatar = tester.widget<Avatar>(find.byType(Avatar));
    expect(avatar.size, AvatarNameCombo.compactAvatarSize);
    expect(avatar.identity, AvatarIdentity.known);
    expect(find.text('(unknown)'), findsNothing);
  });

  testWidgets('pending incoming request: orange name and (unknown)', (
    tester,
  ) async {
    final room = newRoom();
    room.lastEvent = request(room, sender: _stranger, target: client.userID!);
    // Before accept the target's room isn't in m.direct: the old
    // `directChatMatrixID` rule missed it.
    expect(room.directChatMatrixID, isNull);
    await pumpHeader(tester, room);
    final tokens = tokensOf(tester);

    expect(styleOf(tester, 'John Doe').color, tokens.orange);
    expect(styleOf(tester, '(unknown)').color, tokens.orange);
    expect(find.text('(Verified)'), findsNothing);
    final avatar = tester.widget<Avatar>(find.byType(Avatar));
    expect(avatar.identity, AvatarIdentity.unknown);
    expect(avatar.unknownStyle, AvatarUnknownStyle.ringed);
  });

  testWidgets("requester's own pending room: no status line", (tester) async {
    final room = newRoom();
    room.lastEvent = request(
      room,
      sender: client.userID!,
      target: '@42012345678:server',
    );
    await pumpHeader(tester, room);
    // Only the number it was sent to: who they are stays hidden.
    expect(find.text(formatTrustworkId('@42012345678:server')), findsOneWidget);
    expect(find.text('(unknown)'), findsNothing);
    expect(find.text('(Verified)'), findsNothing);
  });

  testWidgets('group: no status line', (tester) async {
    final room = newRoom();
    room.setState(
      Event(
        content: <String, dynamic>{'name': 'Parta'},
        type: EventTypes.RoomName,
        eventId: '\$name${counter++}',
        senderId: _contact,
        stateKey: '',
        originServerTs: DateTime(2026, 10, 22),
        room: room,
      ),
    );
    room.lastEvent = message(room);
    await pumpHeader(tester, room);
    expect(find.text('Parta'), findsOneWidget);
    expect(find.text('(unknown)'), findsNothing);
    expect(find.text('(Verified)'), findsNothing);
  });

  testWidgets('sync error takes over the status line', (tester) async {
    final room = newRoom();
    room.lastEvent = message(room);
    directChat(_contact, room);
    final previous = client.onSyncStatus.value;
    addTearDown(() {
      if (previous != null) client.onSyncStatus.add(previous);
    });
    client.onSyncStatus.add(
      SyncStatusUpdate(SyncStatus.error, error: SdkError(exception: 'down')),
    );
    await pumpHeader(tester, room, animate: false);
    expect(find.text('(Verified)'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}

/// Only [room] is read by [ChatAppBarTitle] outside a tap.
class _FakeChatController extends ChatController {
  _FakeChatController(this._room);

  final Room _room;

  @override
  Room get room => _room;
}
