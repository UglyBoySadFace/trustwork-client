import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix/matrix.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/dialer/decline_with_message_sheet.dart';
import 'package:fluffychat/pages/dialer/dialer.dart';
import 'package:fluffychat/pages/dialer/pip/pip_view.dart';
import 'package:fluffychat/pages/dialer/widgets/call_controls.dart';
import '../../utils/test_client.dart';
import '../../utils/voip_call_harness.dart';

/// What the call screen does during a call and when it ends.
void main() {
  late Client client;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await AppSettings.init(loadWebConfigFile: false);
    client = await prepareTestClient(loggedIn: true);
    client.backgroundSync = false;
  });

  late CallHarness harness;
  late GoRouter router;

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> pumpApp(WidgetTester tester) async {
    final prefs = await tester.runAsync(SharedPreferences.getInstance);
    harness = CallHarness(client, prefs!);
    router = GoRouter(
      navigatorKey: CallHarness.navigatorKey,
      initialLocation: '/rooms/chat',
      routes: [
        // As in the app, pages open in a navigator below the root one.
        ShellRoute(
          builder: (_, _, child) => child,
          routes: [
            GoRoute(
              path: '/rooms',
              builder: (_, _) => const Scaffold(body: Text('Chats')),
              routes: [
                GoRoute(
                  path: 'chat',
                  builder: (_, _) => const Scaffold(body: Text('Chat')),
                ),
              ],
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    addTearDown(() => harness.dispose(tester));
    await tester.pumpWidget(harness.app(router));
    await settle(tester);
  }

  String path() => router.routerDelegate.currentConfiguration.uri.path;

  bool isMinimized(WidgetTester tester) =>
      tester.state<PIPViewState>(find.byType(PIPView)).isFloating;

  final callScreen = find.byType(Calling);
  final hangUp = find.byKey(const Key('DialerHangup'));

  L10n l10n() => L10n.of(CallHarness.navigatorKey.currentContext!);

  Future<CallSession> place(
    WidgetTester tester, {
    CallType type = CallType.kVoice,
    CallState? state = CallState.kInviteSent,
  }) async {
    CallHarness.mockWebRtcChannel();
    await pumpApp(tester);
    final call = await harness.placeCall(type);
    if (state != null) call.setCallState(state);
    await settle(tester);
    expect(callScreen, findsOneWidget);
    return call;
  }

  Future<void> receive(WidgetTester tester, String callId) async {
    unawaited(harness.receiveInvite(callId));
    await settle(tester);
    expect(callScreen, findsOneWidget);
  }

  group('back', () {
    testWidgets('minimizes the call, then acts on the page below', (
      tester,
    ) async {
      CallHarness.mockWebRtcChannel();
      await pumpApp(tester);
      await receive(tester, 'one');

      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(isMinimized(tester), isTrue);
      expect(path(), '/rooms/chat');

      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(path(), '/rooms');
      expect(callScreen, findsOneWidget);
    });

    testWidgets('closes an open sheet first', (tester) async {
      CallHarness.mockWebRtcChannel();
      await pumpApp(tester);
      await receive(tester, 'one');
      unawaited(
        showModalBottomSheet<void>(
          context: tester.element(
            find.descendant(of: callScreen, matching: find.byType(PIPView)),
          ),
          builder: (_) => const DeclineWithMessageSheet(),
        ),
      );
      await settle(tester);

      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.byType(DeclineWithMessageSheet), findsNothing);
      expect(isMinimized(tester), isFalse);
      expect(path(), '/rooms/chat');
    });

    testWidgets('is for the app even when the page below has nowhere to go', (
      tester,
    ) async {
      // Otherwise the app doesn't tell Android anything yet.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      CallHarness.mockWebRtcChannel();
      await pumpApp(tester);
      router.go('/rooms');
      await settle(tester);
      final handlesBack = <Object?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
            handlesBack.add(call.arguments);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      await receive(tester, 'one');

      expect(handlesBack.lastOrNull, isTrue);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));

    testWidgets('closes the end screen', (tester) async {
      final call = await place(tester);
      await harness.voip.onCallReject(harness.room, {'call_id': call.callId});
      await settle(tester);
      expect(callScreen, findsOneWidget);

      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(callScreen, findsNothing);
      expect(path(), '/rooms/chat');
    });
  });

  group('before the invite is sent', () {
    testWidgets('the call can be hung up', (tester) async {
      final call = await place(tester, state: null);
      expect(call.state, CallState.kCreateOffer);

      await tester.tap(hangUp);
      await settle(tester);

      expect(call.callHasEnded, isTrue);
      expect(callScreen, findsNothing);
    });

    testWidgets('the call is given up after 20 seconds', (tester) async {
      final call = await place(tester, state: null);

      await tester.pump(const Duration(seconds: 20));
      await settle(tester);

      expect(call.callHasEnded, isTrue);
      expect(find.text(l10n().callEndNoConnection), findsOneWidget);
    });

    testWidgets('a sent invite stops that timer', (tester) async {
      final call = await place(tester);

      await tester.pump(const Duration(seconds: 21));
      await settle(tester);

      expect(call.state, CallState.kInviteSent);
    });
  });

  group('tells the caller for two seconds why nobody answered:', () {
    Future<void> expectReason(WidgetTester tester, String reason) async {
      await settle(tester);
      expect(find.text(reason), findsOneWidget);
      expect(harness.voip.currentCID, isNull);
      await tester.pump(const Duration(seconds: 2));
      await settle(tester);
      expect(callScreen, findsNothing);
    }

    testWidgets('declined', (tester) async {
      final call = await place(tester);
      await harness.voip.onCallReject(harness.room, {'call_id': call.callId});
      await expectReason(tester, l10n().callEndDeclined);
    });

    testWidgets('busy', (tester) async {
      final call = await place(tester);
      await harness.voip.onCallReject(harness.room, {
        'call_id': call.callId,
        'reason': 'user_busy',
      });
      await expectReason(tester, l10n().callEndBusy);
    });

    testWidgets('no answer', (tester) async {
      final call = await place(tester);
      unawaited(call.hangup(reason: CallErrorCode.inviteTimeout));
      await expectReason(tester, l10n().callEndNoAnswer);
    });
  });

  testWidgets('a minimized call says why in a snack bar', (tester) async {
    final call = await place(tester);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(isMinimized(tester), isTrue);

    await harness.voip.onCallReject(harness.room, {'call_id': call.callId});
    await settle(tester);

    expect(callScreen, findsNothing);
    expect(
      find.descendant(
        of: find.byType(SnackBar),
        matching: find.text(l10n().callEndDeclined),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a new call replaces the end screen at once', (tester) async {
    final call = await place(tester);
    await harness.voip.onCallReject(harness.room, {'call_id': call.callId});
    await settle(tester);
    expect(find.text(l10n().callEndDeclined), findsOneWidget);

    await receive(tester, 'next');
    expect(find.text(l10n().callEndDeclined), findsNothing);
    expect(CallHarness.acceptButton, findsOneWidget);

    // The end screen's own timer must not close the new call.
    await tester.pump(const Duration(seconds: 3));
    expect(CallHarness.acceptButton, findsOneWidget);
  });

  group('closes at once when', () {
    testWidgets('the caller hangs up', (tester) async {
      await place(tester);
      await tester.tap(hangUp);
      await settle(tester);
      expect(callScreen, findsNothing);
    });

    testWidgets('a connected call ends', (tester) async {
      final call = await place(tester, state: CallState.kConnected);
      unawaited(
        harness.voip.onCallHangup(harness.room, {'call_id': call.callId}),
      );
      await settle(tester);
      expect(callScreen, findsNothing);
    });

    testWidgets('an incoming caller gives up', (tester) async {
      CallHarness.mockWebRtcChannel();
      await pumpApp(tester);
      await receive(tester, 'one');
      await harness.voip.onCallHangup(harness.room, {'call_id': 'one'});
      await settle(tester);
      expect(callScreen, findsNothing);
    });
  });

  group('a connected video call', () {
    for (final (headset, speaker) in [
      (null, true),
      ('bluetooth', false),
      ('wired-headset', false),
    ]) {
      testWidgets('plays on ${headset ?? 'the speaker'}', (tester) async {
        final call = await place(tester, type: CallType.kVideo);
        final log = CallHarness.mockWebRtcChannel(
          audioOutputs: [?headset, 'speaker', 'earpiece'],
        );
        call.setCallState(CallState.kConnected);
        await settle(tester);

        expect(log.where((c) => c.startsWith('enableSpeakerphone')), [
          'enableSpeakerphoneButPreferBluetooth null',
        ]);
        expect(
          tester
              .widget<CallControlToggle>(find.byKey(const Key('DialerSpeaker')))
              .on,
          speaker,
        );

        // An ICE restart connects again and must keep the user's choice.
        await tester.tap(find.byKey(const Key('DialerSpeaker')));
        call.setCallState(CallState.kConnecting);
        call.setCallState(CallState.kConnected);
        await settle(tester);
        expect(
          tester
              .widget<CallControlToggle>(find.byKey(const Key('DialerSpeaker')))
              .on,
          !speaker,
        );
      });
    }
  });
}
