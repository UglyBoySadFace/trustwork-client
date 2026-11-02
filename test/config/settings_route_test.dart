import 'dart:async';

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix/matrix.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/config/routes.dart';
import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/my_info/my_info_page.dart';
import 'package:fluffychat/pages/settings/settings.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/trustwork/upper_navbar.dart';
import '../utils/test_client.dart';
import '../utils/trustwork_test_helpers.dart';

/// [TestMatrixState] whose `widget` exists, so `loggedOutRedirect` (which
/// reads `Matrix.of(context).widget.clients`) works in a bare router.
class _RoutedMatrixState extends TestMatrixState {
  _RoutedMatrixState(Client client, SharedPreferences store)
    : super(client: client, store: store);

  @override
  Matrix get widget => Matrix(clients: [client], store: store);
}

/// The Android back button / swipe-back gesture.
Future<void> systemBack(WidgetTester tester) => tester.binding.handlePopRoute();

void main() {
  late Client client;
  late SharedPreferences prefs;

  setUpAll(() async {
    client = await prepareTestClient(loggedIn: true);
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    prefs = await SharedPreferences.getInstance();
  });

  /// The REAL top-level `/settings` route from [AppRoutes.routes], next to
  /// stand-in Calls / My Info tabs that mirror the app's StatefulShellRoute.
  Widget buildApp(String initialLocation) {
    final settingsRoute = AppRoutes.routes.firstWhere(
      (r) =>
          r is ShellRoute &&
          r.routes.any((c) => c is GoRoute && c.path == '/settings'),
    );
    final router = GoRouter(
      initialLocation: initialLocation,
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => shell,
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/calls',
                  builder: (context, _) => Scaffold(
                    body: TextButton(
                      onPressed: () => context.push('/settings'),
                      child: const Text('calls-tab'),
                    ),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/me',
                  builder: (context, _) => Scaffold(
                    body: TextButton(
                      onPressed: () => context.push('/settings/homeserver'),
                      child: const Text('me-tab'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        settingsRoute,
      ],
    );
    addTearDown(router.dispose);
    final state = _RoutedMatrixState(client, prefs);
    return Builder(
      builder: (context) => MaterialApp.router(
        theme: FluffyThemes.buildTheme(context, Brightness.dark),
        localizationsDelegates: L10n.localizationsDelegates,
        supportedLocales: L10n.supportedLocales,
        routerConfig: router,
        builder: (context, child) =>
            Provider<MatrixState>.value(value: state, child: child!),
      ),
    );
  }

  for (final (tab, label) in [('/calls', 'calls-tab'), ('/me', 'me-tab')]) {
    testWidgets('Settings pushed from $tab: its back arrow returns to $tab', (
      tester,
    ) async {
      await tester.pumpWidget(buildApp(tab));
      await tester.pumpAndSettle();
      expect(find.text(label), findsOneWidget);

      final router = GoRouter.of(tester.element(find.text(label)));
      unawaited(router.push('/settings'));
      await tester.pumpAndSettle();
      expect(find.byType(Settings), findsOneWidget);

      await tester.tap(find.byType(UpperNavBarBackButton));
      await tester.pumpAndSettle();
      expect(find.byType(Settings), findsNothing);
      expect(find.text(label), findsOneWidget);
      expect(router.routerDelegate.currentConfiguration.uri.path, tab);
      await tester.pump(const Duration(seconds: 30));
    });
  }

  testWidgets('Settings pushed from /calls: system back returns to /calls', (
    tester,
  ) async {
    await tester.pumpWidget(buildApp('/calls'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('calls-tab'));
    await tester.pumpAndSettle();
    expect(find.byType(Settings), findsOneWidget);

    await systemBack(tester);
    await tester.pumpAndSettle();
    expect(find.byType(Settings), findsNothing);
    expect(find.text('calls-tab'), findsOneWidget);
    await tester.pump(const Duration(seconds: 30));
  });

  testWidgets('a settings sub-page opened from /me goes back to /me', (
    tester,
  ) async {
    await tester.pumpWidget(buildApp('/me'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('me-tab'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('me-tab'), findsNothing);

    await systemBack(tester);
    await tester.pumpAndSettle();
    expect(find.text('me-tab'), findsOneWidget);
    await tester.pump(const Duration(seconds: 30));
  });

  testWidgets('a pushed Settings page leads on to a sub-page and back', (
    tester,
  ) async {
    await tester.pumpWidget(buildApp('/calls'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('calls-tab'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.forum_outlined));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(Settings), findsNothing);

    await systemBack(tester);
    await tester.pumpAndSettle();
    expect(find.byType(Settings), findsOneWidget);

    await systemBack(tester);
    await tester.pumpAndSettle();
    expect(find.text('calls-tab'), findsOneWidget);
    await tester.pump(const Duration(seconds: 30));
  });

  testWidgets('Settings offers Help and Report wrongdoing, but no Logout', (
    tester,
  ) async {
    await tester.pumpWidget(buildApp('/calls'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('calls-tab'));
    await tester.pumpAndSettle();

    expect(find.text('Logout'), findsNothing);
    expect(find.text('How to report wrongdoing'), findsOneWidget);

    await tester.tap(find.text('Help'));
    await tester.pump();
    expect(
      find.text(
        'This awesome feature will be available in the fully fledged version of '
        'Trustwork.',
      ),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 30));
  });

  testWidgets('My Info opened from Account goes back to Account', (
    tester,
  ) async {
    await tester.pumpWidget(buildApp('/calls'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('calls-tab'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Account'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.text('My Info'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(MyInfoPage), findsOneWidget);

    await systemBack(tester);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(MyInfoPage), findsNothing);
    // The Account page, not the tab Settings was opened from.
    expect(find.text('Delete account'), findsOneWidget);
    expect(find.text('calls-tab'), findsNothing);
    await tester.pump(const Duration(seconds: 30));
  });
}
