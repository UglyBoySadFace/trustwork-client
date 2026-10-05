import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix/matrix.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/widgets/layouts/trustwork_tab_shell.dart';
import 'package:fluffychat/widgets/matrix.dart';
import '../utils/test_client.dart';
import '../utils/trustwork_test_helpers.dart';

/// System back inside [TrustworkTabShell]: Calls / My Info roots go to Chats
/// first, the Chats root and pushed pages keep the default behaviour.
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
  });

  late GoRouter router;
  late List<String> platformCalls;

  /// Router parsing and page transitions; no pumpAndSettle because the
  /// shell's sync stream timers never settle.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> pumpShell(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await tester.runAsync(SharedPreferences.getInstance);
    final state = TestMatrixState(client: client, store: prefs);

    // An unhandled back asks the platform to close the app.
    platformCalls = [];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        platformCalls.add(call.method);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    Widget page(String name) => Center(child: Text(name));
    router = GoRouter(
      initialLocation: '/rooms',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) =>
              TrustworkTabShell(navigationShell: shell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/rooms',
                  builder: (_, _) => page('Chats root'),
                  routes: [
                    GoRoute(path: 'chat', builder: (_, _) => page('Chat page')),
                  ],
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/calls',
                  builder: (_, _) => page('Calls root'),
                  routes: [
                    GoRoute(
                      path: 'detail',
                      builder: (_, _) => page('Calls detail'),
                    ),
                  ],
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/me',
                  builder: (_, _) => page('My Info root'),
                  routes: [
                    GoRoute(
                      path: 'detail',
                      builder: (_, _) => page('My Info detail'),
                    ),
                  ],
                ),
              ],
            ),
          ],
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
    await settle(tester);
  }

  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await settle(tester);
  }

  Future<void> drain(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(seconds: 5));
    }
  }

  String path() => router.routerDelegate.currentConfiguration.uri.path;

  for (final (tab, root) in [
    ('/calls', 'Calls root'),
    ('/me', 'My Info root'),
  ]) {
    testWidgets('back on the $root goes to Chats, not out of the app', (
      tester,
    ) async {
      await pumpShell(tester);
      router.go(tab);
      await settle(tester);
      expect(find.text(root), findsOneWidget);

      await back(tester);

      expect(find.text('Chats root'), findsOneWidget);
      expect(path(), '/rooms');
      expect(platformCalls, isNot(contains('SystemNavigator.pop')));

      await drain(tester);
    });
  }

  testWidgets('back on the Chats root closes the app', (tester) async {
    await pumpShell(tester);
    expect(find.text('Chats root'), findsOneWidget);

    await back(tester);

    expect(platformCalls, contains('SystemNavigator.pop'));

    await drain(tester);
  });

  testWidgets('second back after Calls -> Chats closes the app', (
    tester,
  ) async {
    await pumpShell(tester);
    router.go('/calls');
    await settle(tester);

    await back(tester);
    expect(platformCalls, isNot(contains('SystemNavigator.pop')));
    await back(tester);

    expect(platformCalls, contains('SystemNavigator.pop'));

    await drain(tester);
  });

  for (final (tab, detail, root) in [
    ('/calls', 'Calls detail', 'Calls root'),
    ('/me', 'My Info detail', 'My Info root'),
  ]) {
    testWidgets('back on a pushed $detail pops only that page', (tester) async {
      await pumpShell(tester);
      router.go(tab);
      await settle(tester);
      unawaited(router.push('$tab/detail'));
      await settle(tester);
      expect(find.text(detail), findsOneWidget);

      await back(tester);

      expect(find.text(detail), findsNothing);
      expect(find.text(root), findsOneWidget);
      expect(path(), tab);
      expect(platformCalls, isNot(contains('SystemNavigator.pop')));

      await drain(tester);
    });
  }

  testWidgets('back on a pushed chat in the Chats branch pops that page', (
    tester,
  ) async {
    await pumpShell(tester);
    unawaited(router.push('/rooms/chat'));
    await settle(tester);
    expect(find.text('Chat page'), findsOneWidget);

    await back(tester);

    expect(find.text('Chat page'), findsNothing);
    expect(find.text('Chats root'), findsOneWidget);
    expect(platformCalls, isNot(contains('SystemNavigator.pop')));

    await drain(tester);
  });
}
