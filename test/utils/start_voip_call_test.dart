import 'dart:async';

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix/matrix.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/contact_request_room_title.dart';
import 'package:fluffychat/utils/voip/start_voip_call.dart';
import 'test_client.dart';
import 'voip_call_harness.dart';

void main() {
  late Client client;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await AppSettings.init(loadWebConfigFile: false);
    client = await prepareTestClient(loggedIn: true);
    client.backgroundSync = false;
  });

  late CallHarness harness;

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> pumpApp(WidgetTester tester) async {
    CallHarness.mockWebRtcChannel();
    final prefs = await tester.runAsync(SharedPreferences.getInstance);
    harness = CallHarness(client, prefs!);
    final router = GoRouter(
      navigatorKey: CallHarness.navigatorKey,
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('Chat')),
        ),
      ],
    );
    addTearDown(router.dispose);
    addTearDown(() => harness.dispose(tester));
    await tester.pumpWidget(harness.app(router));
    await settle(tester);
  }

  void start(WidgetTester tester) =>
      unawaited(startVoipCall(tester.element(find.text('Chat')), harness.room));

  L10n l10n() => L10n.of(CallHarness.navigatorKey.currentContext!);

  testWidgets('a double tap places one call, to the other user only', (
    tester,
  ) async {
    await pumpApp(tester);

    start(tester);
    start(tester);
    await settle(tester);
    await tester.tap(find.text(l10n().voiceCall));
    await settle(tester);

    expect(find.text(l10n().voiceCall), findsNothing);
    expect(harness.voip.calls.values.single.remoteUserId, callPeer);
  });

  testWidgets('a call back to a stranger is for them only', (tester) async {
    await pumpApp(tester);
    harness.room.directChatMatrixID = null;
    ContactRequestEventIndex.record(
      Event(
        type: contactRequestEventType,
        content: const {'requester_matrix_id': callPeer},
        eventId: r'$request',
        senderId: callPeer,
        originServerTs: DateTime(2026),
        room: harness.room,
      ),
    );

    start(tester);
    await settle(tester);
    await tester.tap(find.text(l10n().voiceCall));
    await settle(tester);

    expect(harness.voip.calls.values.single.remoteUserId, callPeer);
  });

  testWidgets('during a call there is no second one', (tester) async {
    await pumpApp(tester);
    unawaited(harness.receiveInvite('one'));
    await settle(tester);

    start(tester);
    await settle(tester);

    expect(find.text(l10n().voiceCall), findsNothing);
    expect(find.text(l10n().alreadyInACall), findsWidgets);
    expect(harness.voip.calls, hasLength(1));
  });

  testWidgets('a call that comes in before voice or video was chosen wins', (
    tester,
  ) async {
    await pumpApp(tester);
    start(tester);
    await settle(tester);
    final voiceCall = tester.widget<InkWell>(
      find.ancestor(
        of: find.text(l10n().voiceCall),
        matching: find.byType(InkWell),
      ),
    );

    unawaited(harness.receiveInvite('one'));
    await settle(tester);
    // Under the call now: the tap was on its way.
    voiceCall.onTap!();
    await settle(tester);

    expect(harness.voip.calls.keys.map((id) => id.callId), ['one']);
    expect(harness.voip.currentCID?.callId, 'one');
  });
}
