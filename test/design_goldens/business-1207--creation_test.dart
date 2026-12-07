// ignore_for_file: file_names

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix/matrix.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/business_accounts/business_account_create_page.dart';
import 'package:fluffychat/pages/business_accounts/business_account_edit_page.dart';
import 'package:fluffychat/pages/business_accounts/business_verified_page.dart';
import 'package:fluffychat/pages/business_accounts/business_verify_page.dart';
import 'package:fluffychat/pages/business_accounts/business_widgets.dart';
import 'package:fluffychat/utils/business/business_accounts_service.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/widgets/matrix.dart';
import '../business/business_accounts_service_test.dart' show accountJson;
import '../utils/test_client.dart';
import '../utils/trustwork_test_helpers.dart';

/// Goldens of the business creation, verification and edit frames
/// (`design/figma-business/business-1207/`: 1703:26466, 1714:4985,
/// 1714:4890, 1724:4382, 1724:4456, 1726:4382, 1726:4435), 393 wide at a
/// device pixel ratio of 1 under the frames' 50pt status bar.
///
/// Expected differences from the design PNGs, on purpose:
/// - the 60pt WhatsApp-sized nav bar (Debugging 02) moves everything 12
///   down;
/// - the uploaded logo is the building placeholder (no media in tests),
///   not the designer's "ABC. COMPANY" sample;
/// - the edit screen is titled "Edit business info" (the frame repeats the
///   creation title) and has no authorization checkbox;
/// - "8-character" instead of "8-digit": the codes have letters;
/// - the found-company state has the box ticked, so the button shows
///   enabled as in the frame.
const _frame = Size(393, 1088);
const _statusBar = 50.0;

const _name = '[Company name]';
const _ico = '27074358';
const _dataBox = 'abcd123';
const _logo = 'mxc://server/logo';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Client client;
  late List<Map<String, dynamic>> accounts;

  setUpAll(() async => client = await prepareTestClient(loggedIn: true));

  setUp(() {
    accounts = [];
    mockSecureStorage();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    TrustworkApiService.instance.dio.httpClientAdapter = MockAdapter((
      options,
    ) async {
      if (options.path == '/business-accounts/company-lookup') {
        final ico = options.queryParameters['ico'];
        return ico == _ico
            ? jsonBody(200, {
                'ico': _ico,
                'name': _name,
                'data_box_id': _dataBox,
              })
            : jsonBody(404, {'detail': 'company_not_found'});
      }
      if (options.path.endsWith('/verify')) {
        return jsonBody(400, {'detail': 'invalid_code'});
      }
      return jsonBody(200, accounts);
    });
  });

  Map<String, dynamic> account({String status = 'approved'}) => {
    ...accountJson(7, _name, status: status, myRole: 'admin'),
    'ico': _ico,
    'data_box_id': _dataBox,
    'logo_url': _logo,
  };

  Future<void> settle(WidgetTester tester) async {
    // Not pumpAndSettle: a focused field's cursor blinks forever.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> pumpPage(
    WidgetTester tester,
    String location, {
    String? initialLogoUrl,
  }) async {
    final service = BusinessAccountsService.forTesting();
    await tester.runAsync(service.refresh);

    tester.view.physicalSize = _frame;
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: _statusBar);
    addTearDown(tester.view.reset);

    int idOf(GoRouterState s) => int.parse(s.pathParameters['id']!);
    final router = GoRouter(
      initialLocation: location,
      routes: [
        GoRoute(
          path: businessAccountsPath,
          builder: (_, _) => const SizedBox(),
          routes: [
            GoRoute(
              path: 'new',
              builder: (_, _) => BusinessAccountCreatePage(
                service: service,
                initialLogoUrl: initialLogoUrl,
              ),
            ),
            GoRoute(
              path: ':id/verify',
              builder: (_, s) =>
                  BusinessVerifyPage(accountId: idOf(s), service: service),
            ),
            GoRoute(
              path: ':id/verified',
              builder: (_, s) =>
                  BusinessVerifiedPage(accountId: idOf(s), service: service),
            ),
            GoRoute(
              path: ':id/edit',
              builder: (_, s) =>
                  BusinessAccountEditPage(accountId: idOf(s), service: service),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      Provider<MatrixState>.value(
        value: TestMatrixState(client: client),
        child: Builder(
          builder: (context) => MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: FluffyThemes.buildTheme(context, Brightness.dark),
            localizationsDelegates: L10n.localizationsDelegates,
            supportedLocales: L10n.supportedLocales,
            routerConfig: router,
          ),
        ),
      ),
    );
    await settle(tester);
  }

  Future<void> enterIco(WidgetTester tester, String ico) async {
    await tester.enterText(find.byKey(const Key('BusinessIcoField')), ico);
    await tester.pump();
    await tester.pump(BusinessAccountCreatePage.lookupDebounce);
    // Off the field: no cursor in the golden.
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(tester);
  }

  Future<void> golden(WidgetTester tester, String name) async {
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/business-1207--$name.png'),
    );
    // Let a logo's media lookup time out before the test ends.
    await tester.pump(const Duration(seconds: 11));
  }

  testWidgets('create, empty (1703:26466)', (tester) async {
    await pumpPage(tester, '$businessAccountsPath/new');
    await golden(tester, 'create-empty');
  });

  testWidgets('create, company not found (1714:4985)', (tester) async {
    await pumpPage(tester, '$businessAccountsPath/new');
    await enterIco(tester, '12345679');
    await golden(tester, 'create-not-found');
  });

  testWidgets('create, company found with a logo (1714:4890)', (tester) async {
    await pumpPage(tester, '$businessAccountsPath/new', initialLogoUrl: _logo);
    await enterIco(tester, _ico);
    await tester.tap(find.byKey(const Key('BusinessAuthorizedCheckbox')));
    await settle(tester);
    await golden(tester, 'create-found');
  });

  testWidgets('verify (1724:4382)', (tester) async {
    accounts = [account(status: 'pending_verification')];
    await pumpPage(tester, '$businessAccountsPath/7/verify');
    await tester.enterText(
      find.byKey(const Key('BusinessCodeField')),
      'WA2FS593',
    );
    await settle(tester);
    await golden(tester, 'verify');
  });

  testWidgets('verify, wrong code (1724:4456)', (tester) async {
    accounts = [account(status: 'pending_verification')];
    await pumpPage(tester, '$businessAccountsPath/7/verify');
    await tester.enterText(
      find.byKey(const Key('BusinessCodeField')),
      'WA2FS593',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('BusinessVerifyButton')));
    await settle(tester);
    await golden(tester, 'verify-error');
  });

  testWidgets('confirmation (1726:4382)', (tester) async {
    accounts = [account()];
    await pumpPage(tester, '$businessAccountsPath/7/verified');
    await golden(tester, 'confirmation');
  });

  testWidgets('edit (1726:4435)', (tester) async {
    accounts = [account()];
    await pumpPage(tester, '$businessAccountsPath/7/edit');
    await golden(tester, 'edit');
  });
}
