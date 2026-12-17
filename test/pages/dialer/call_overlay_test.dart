import 'dart:async';

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix/matrix.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webrtc_interface/webrtc_interface.dart';

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/dialer/dialer.dart';
import 'package:fluffychat/widgets/trustwork/call_button.dart';
import '../../utils/test_client.dart';
import '../../utils/voip_call_harness.dart';

/// Where and when [VoipPlugin] shows the call screen.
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
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> pumpApp(
    WidgetTester tester, {
    Future<void> Function()? beforeFirstFrame,
  }) async {
    CallHarness.mockWebRtcChannel();
    final prefs = await tester.runAsync(SharedPreferences.getInstance);
    harness = CallHarness(client, prefs!);
    Widget page(String name) => Scaffold(body: Center(child: Text(name)));
    GoRoute tab(String path) => GoRoute(
      path: path,
      builder: (_, _) => page('$path root'),
      routes: [
        GoRoute(path: 'detail', builder: (_, _) => page('$path detail')),
      ],
    );
    router = GoRouter(
      navigatorKey: CallHarness.navigatorKey,
      initialLocation: '/rooms',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => shell,
          branches: [
            for (final path in ['/rooms', '/calls', '/me'])
              StatefulShellBranch(routes: [tab(path)]),
          ],
        ),
        GoRoute(path: '/settings', builder: (_, _) => page('/settings root')),
      ],
    );
    addTearDown(router.dispose);
    addTearDown(() => harness.dispose(tester));
    await beforeFirstFrame?.call();
    await tester.pumpWidget(harness.app(router));
    await settle(tester);
  }

  final callScreen = find.byType(Calling).hitTestable();

  group('an incoming call covers', () {
    for (final path in [
      '/rooms',
      '/rooms/detail',
      '/calls',
      '/calls/detail',
      '/me',
    ]) {
      testWidgets(path, (tester) async {
        await pumpApp(tester);
        router.go(path);
        await settle(tester);

        unawaited(harness.receiveInvite('one'));
        await settle(tester);

        expect(callScreen, findsOneWidget);
      });
    }

    testWidgets('a page above the tabs, opened before or after it', (
      tester,
    ) async {
      await pumpApp(tester);
      unawaited(router.push('/settings'));
      await settle(tester);

      unawaited(harness.receiveInvite('one'));
      await settle(tester);
      expect(callScreen, findsOneWidget);

      router.pop();
      await settle(tester);
      router.go('/me');
      await settle(tester);
      unawaited(router.push('/settings'));
      await settle(tester);
      expect(callScreen, findsOneWidget);
    });
  });

  testWidgets('an incoming call that starts the app is shown', (tester) async {
    await pumpApp(
      tester,
      beforeFirstFrame: () async {
        unawaited(harness.receiveInvite('one'));
        await tester.idle();
      },
    );

    expect(callScreen, findsOneWidget);
  });

  bool canAccept(WidgetTester tester) =>
      tester.widget<CallButton>(CallHarness.acceptButton).onPressed != null;

  group('while the microphone permission is being asked', () {
    late Completer<MediaStream> permission;

    Future<void> pumpRinging(WidgetTester tester) async {
      await pumpApp(tester);
      permission = Completer();
      harness.plugin.microphone = () => permission.future;
      unawaited(harness.receiveInvite('one').catchError((_) {}));
      await settle(tester);
    }

    testWidgets('the call shows, and can be accepted afterwards', (
      tester,
    ) async {
      await pumpRinging(tester);
      expect(callScreen, findsOneWidget);
      expect(canAccept(tester), isFalse);
      final screen = tester.state(find.byType(Calling));

      permission.complete(FakeMediaStream());
      await settle(tester);

      expect(canAccept(tester), isTrue);
      expect(tester.state(find.byType(Calling)), same(screen));
    });

    testWidgets('the call can be declined', (tester) async {
      await pumpRinging(tester);
      final call = harness.call('one');

      await tester.tap(CallHarness.refuseButton);
      await settle(tester);

      expect(call.callHasEnded, isTrue);
      expect(find.byType(Calling), findsNothing);
    });

    testWidgets('an answer from outside waits for it', (tester) async {
      await pumpRinging(tester);
      final call = harness.call('one');

      // The fake homeserver doesn't take the answer.
      unawaited(harness.plugin.answerCall(call).catchError((_) {}));
      await settle(tester);
      expect(CallHarness.acceptButton, findsNothing);
      expect(call.state, CallState.kFledgling);

      permission.complete(FakeMediaStream());
      await settle(tester);
      expect(call.state, CallState.kConnecting);
    });

    testWidgets('a refusal ends the call and tells both sides why', (
      tester,
    ) async {
      await pumpRinging(tester);

      permission.completeError(Exception('denied'));
      await settle(tester);

      expect(find.byType(Calling), findsNothing);
      final (:type, :content) = harness.room.sent.single;
      expect(type, EventTypes.CallReject);
      expect(content, containsPair('call_id', 'one'));
      expect(content, containsPair('reason', 'user_media_failed'));
      expect(
        find.text(
          L10n.of(CallHarness.navigatorKey.currentContext!).callNeedsMicrophone,
        ),
        findsOneWidget,
      );
    });

    for (final next in [null, 'two']) {
      testWidgets('a call that ended meanwhile stays over '
          '${next == null ? '' : 'and leaves the next one alone'}', (
        tester,
      ) async {
        await pumpRinging(tester);
        final ended = harness.call('one');
        await harness.voip.onCallHangup(harness.room, {'call_id': 'one'});
        if (next != null) {
          harness.plugin.microphone = () async => FakeMediaStream();
          unawaited(harness.receiveInvite(next));
        }
        await settle(tester);

        final microphone = FakeMediaStream();
        permission.complete(microphone);
        await settle(tester);

        expect(ended.callHasEnded, isTrue);
        expect(microphone.disposed, isTrue);
        expect(harness.voip.currentCID?.callId, next);
        expect(harness.voip.calls.keys.map((id) => id.callId), [?next]);
        expect(find.byType(Calling), findsNWidgets(next == null ? 0 : 1));
      });
    }
  });

  testWidgets('a second caller hears busy, and the first call rings on', (
    tester,
  ) async {
    await pumpApp(tester);
    unawaited(harness.receiveInvite('one'));
    await settle(tester);

    unawaited(harness.receiveInvite('two'));
    await settle(tester);

    final (:type, :content) = harness.room.sent.single;
    expect(type, EventTypes.CallReject);
    expect(content, containsPair('call_id', 'two'));
    expect(content, containsPair('reason', 'user_busy'));
    expect(harness.voip.calls.keys.map((id) => id.callId), ['one']);
    expect(harness.call('one').isRinging, isTrue);
    expect(callScreen, findsOneWidget);
    expect(canAccept(tester), isTrue);
  });
}
