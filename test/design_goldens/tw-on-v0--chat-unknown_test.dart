// ignore_for_file: file_names

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/pages/chat/chat.dart';
import 'package:fluffychat/pages/chat/chat_input_row.dart';
import 'package:fluffychat/pages/chat/events/bubble_meta.dart';
import 'package:fluffychat/pages/chat/events/chat_bubble.dart';
import 'package:fluffychat/pages/chat/events/contact_request_bubble.dart';
import 'package:fluffychat/pages/chat/events/day_divider.dart';
import 'package:fluffychat/pages/chat/pending_request_action_bar.dart';
import 'package:fluffychat/pages/chat/seen_by_row.dart';
import 'package:fluffychat/pages/chat/typing_indicators.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import '../utils/trustwork_test_helpers.dart';
import 'chat_verified_goldens.dart';

/// CHAT_unknown (308:1817), built as decision C4 (a): the target's view of
/// an incoming contact request from "John Doe" that isn't accepted yet. The
/// real `ChatPageWithRoom` renders it: the orange "(unknown)" header
/// (plan 18), the day divider, the request's initial message as an orange
/// incoming bubble with its time, and the request's actions in the composer
/// slot.
///
/// Intentional differences from the design PNG (C4, "there is no messaging
/// before a contact request is accepted"):
/// - no outgoing bubbles (18:57, 18:59), no read ticks and no typing bubble:
///   the frame's two-way exchange can't happen before accept.
/// - the Accept / Decline / Block / Request more info bar instead of the iOS
///   keyboard. It has no design frame: `BASIC_Button` pills in the
///   decline/answer tones, with the text actions above them.
/// - a centred system row "John Doe wants to connect" above the bubble: the
///   request card's remaining content (plan 21 step 1).
///
/// Other expected differences:
/// - no status bar (system UI). The reversed timeline hugs the bar, so the
///   divider and the bubble sit just above it instead of under the header.
/// - `en` locale: "Thu 23. 10." and "6:56 PM" instead of "Čtv. 23. 10." and
///   "18.56".
/// - header differences listed in plan 18: the requester's initials in the
///   ringed unknown avatar instead of the astronaut, solid orange instead of
///   the Orange gradient, and the 68pt nav bar. The call icon is hidden
///   until accept (logic map: not part of C4), and so is the
///   `EncryptionButton` (verify 2026-09-29 A1: no encryption toggle before
///   accepting).
void main() {
  late Client client;

  setUpAll(() async {
    client = await prepareChatUnknownClient();
  });

  setUp(() {
    mockSecureStorage();
    ContactRequestActions.reset();
    // The page checks whether the (non-DM) room is a group invite.
    TrustworkApiService.instance.dio.httpClientAdapter = MockAdapter(
      (_) async => jsonBody(200, <Object>[]),
    );
  });

  testWidgets('tw-on-v0--chat-unknown', (tester) async {
    await pumpChatVerifiedPage(tester, client, contacts: const {});
    FocusManager.instance.primaryFocus?.unfocus();
    await settleChatPage(tester);

    final controller = tester.state<ChatController>(
      find.byType(ChatPageWithRoom),
    );
    expect(controller.pendingIncomingRequest?.eventId, r'$request');
    expect(controller.canSendMessages, isFalse);

    // Header: unknown, and no call before accept.
    expect(find.text('John Doe'), findsOneWidget);
    expect(find.text('(unknown)'), findsOneWidget);
    expect(find.byTooltip('Place call'), findsNothing);

    // Timeline: one divider, the system row, one orange incoming bubble with
    // a tail and its time; nothing outgoing, no ticks, no typing, no
    // seen-by avatars.
    expect(find.byType(DayDivider), findsOneWidget);
    expect(find.text('Thu 23. 10.'), findsOneWidget);
    expect(find.text('John Doe wants to connect'), findsOneWidget);
    final bubbles = tester
        .widgetList<ChatBubble>(find.byType(ChatBubble))
        .map((b) => (b.tone, b.tail))
        .toList();
    expect(bubbles, [(BubbleTone.unknown, true)]);
    final metas = tester.widgetList<BubbleMeta>(find.byType(BubbleMeta));
    expect(metas.map((m) => m.delivery), [BubbleDelivery.none]);
    expect(find.text('6:56 PM'), findsOneWidget);
    expect(find.byType(TypingIndicators), findsNothing);
    expect(find.byType(SeenByRow), findsNothing);

    // Composer slot: the request bar, no composer.
    expect(find.byType(PendingRequestActionBar), findsOneWidget);
    expect(find.byType(ChatInputRow), findsNothing);
    for (final label in ['Accept', 'Decline', 'Block', 'Request more info']) {
      expect(find.text(label), findsOneWidget);
    }

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/tw-on-v0--chat-unknown.png'),
    );

    await disposeChatPage(tester);
  });
}
