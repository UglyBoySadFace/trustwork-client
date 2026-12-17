import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix/matrix.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/pages/new_conversation/new_conversation_page.dart';
import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/contacts/contacts_cache.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/utils/trustwork_identity.dart';
import 'package:fluffychat/widgets/matrix.dart';
import '../design_goldens/golden_harness.dart';
import '../utils/fake_call_to_connect_voip.dart';
import '../utils/test_client.dart';
import '../utils/trustwork_test_helpers.dart';

void main() {
  late Client client;

  setUpAll(() async {
    client = await prepareTestClient(loggedIn: true);
  });

  Future<void> pump(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      ContactsCache.storageKey: jsonEncode(<String, String>{
        '@u420444555666:s': 'Adam Cipro',
      }),
    });
    final prefs = await tester.runAsync(SharedPreferences.getInstance);
    final matrixState = TestMatrixState(client: client, store: prefs)
      ..contactsCache.loadFromStore(prefs!);
    await pumpDesignFrame(
      tester,
      Provider<MatrixState>.value(
        value: matrixState,
        child: const NewConversationPage(mode: NewConversationMode.call),
      ),
      frame: const Size(393, 852),
    );
  }

  testWidgets('new call lists contacts above a dialpad', (tester) async {
    await pump(tester);
    expect(find.text('New call'), findsOneWidget);
    expect(find.text('Select a person you want to call'), findsOneWidget);
    expect(find.text('Adam Cipro'), findsOneWidget);
    expect(
      find.text('Enter a Trustwork number you want to call'),
      findsOneWidget,
    );
  });

  testWidgets('a too short number is refused', (tester) async {
    await pump(tester);
    for (final key in ['4', '2', '0']) {
      await tester.tap(find.byKey(Key('DialpadKey-$key')));
    }
    await tester.tap(find.byKey(const Key('DialpadAction')));
    await tester.pump();
    expect(find.text('This is not a valid Trustwork number.'), findsOneWidget);
  });

  testWidgets('searching hides the dialpad for the keyboard', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('NewConversationSearch')));
    await tester.pump();
    expect(find.byKey(const Key('DialpadKey-1')), findsNothing);
    await tester.enterText(
      find.byKey(const Key('NewConversationSearch')),
      'zzz',
    );
    await tester.pump();
    expect(find.text('Adam Cipro'), findsNothing);
  });

  testWidgets('a dialled Extra ID comes back to the new-chat page', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await tester.runAsync(SharedPreferences.getInstance);
    final matrixState = TestMatrixState(client: client, store: prefs);
    Object? picked;
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => TextButton(
            onPressed: () async =>
                picked = await context.push<TrustworkDialTarget>('/number'),
            child: const Text('open'),
          ),
          routes: [
            GoRoute(
              path: 'number',
              builder: (_, _) =>
                  const NewConversationPage(mode: NewConversationMode.chat),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    tester.view.physicalSize = const Size(393, 852) * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Builder(
        builder: (context) => MaterialApp.router(
          theme: FluffyThemes.buildTheme(context, Brightness.dark),
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          routerConfig: router,
          builder: (context, child) =>
              Provider<MatrixState>.value(value: matrixState, child: child!),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    for (final key in '42077683617007'.split('')) {
      await tester.tap(find.byKey(Key('DialpadKey-$key')));
    }
    await tester.tap(find.byKey(const Key('DialpadAction')));
    await tester.pumpAndSettle();

    expect(
      picked,
      TrustworkDialTarget('@u420776836170:$trustworkServerName', extraId: 7),
    );
  });

  testWidgets('calling someone who already asked me opens the requests', (
    tester,
  ) async {
    mockSecureStorage();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await tester.runAsync(SharedPreferences.getInstance);
    final voip = FakeVoip(client);
    final matrixState = TestMatrixState(client: client, store: prefs)
      ..voipPlugin = FakeVoipPlugin(voip);
    TrustworkApiService.instance.dio.httpClientAdapter = MockAdapter(
      (options) async => options.method == 'POST'
          ? jsonBody(409, {'detail': 'accept it instead'})
          : jsonBody(200, const []),
    );
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) =>
              const NewConversationPage(mode: NewConversationMode.call),
        ),
        GoRoute(
          path: '/rooms/contacts/requests',
          builder: (_, _) => const Text('Contact requests'),
        ),
      ],
    );
    addTearDown(router.dispose);
    tester.view.physicalSize = const Size(393, 852) * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Builder(
        builder: (context) => MaterialApp.router(
          theme: FluffyThemes.buildTheme(context, Brightness.dark),
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          routerConfig: router,
          builder: (context, child) =>
              Provider<MatrixState>.value(value: matrixState, child: child!),
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final key in '420776836170'.split('')) {
      await tester.tap(find.byKey(Key('DialpadKey-$key')));
    }
    await tester.tap(find.byKey(const Key('DialpadAction')));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('Contact requests'), findsOneWidget);
    expect(voip.invites, isEmpty);
  });
}
