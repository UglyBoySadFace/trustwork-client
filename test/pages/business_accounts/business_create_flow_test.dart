import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix/matrix.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/business_accounts/business_account_create_page.dart';
import 'package:fluffychat/pages/business_accounts/business_account_detail_page.dart';
import 'package:fluffychat/pages/business_accounts/business_account_edit_page.dart';
import 'package:fluffychat/pages/business_accounts/business_accounts_page.dart';
import 'package:fluffychat/pages/business_accounts/business_form_widgets.dart';
import 'package:fluffychat/pages/business_accounts/business_verified_page.dart';
import 'package:fluffychat/pages/business_accounts/business_verify_page.dart';
import 'package:fluffychat/utils/business/business_accounts_service.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/widgets/matrix.dart';
import '../../business/business_accounts_service_test.dart' show accountJson;
import '../../utils/test_client.dart';
import '../../utils/trustwork_test_helpers.dart';

/// IČOs the fake registry knows.
const _found = '27074358';
const _notFound = '12345679';
const _badChecksum = '11111111';
const _registryDown = '22222222';
const _taken = '45274649';

const _goodCode = 'WA2FS593';
const _expiredCode = 'EXPIRED1';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Client client;
  late List<Map<String, dynamic>> accounts;
  late List<String> requests;
  late List<Object?> bodies;
  late List<String> lookups;
  late BusinessAccountsService service;
  late GoRouter router;
  late int resends;

  /// Whether the registry answers [_registryDown] again.
  late bool registryBack;

  setUpAll(() async => client = await prepareTestClient(loggedIn: true));

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    mockSecureStorage();
    requests = [];
    bodies = [];
    lookups = [];
    accounts = [];
    resends = 0;
    registryBack = false;
    service = BusinessAccountsService.forTesting();
    TrustworkApiService.instance.dio.httpClientAdapter = MockAdapter((
      options,
    ) async {
      final path = options.path;
      requests.add('${options.method} $path');
      final parts = path.split('/');
      final id = parts.length > 2 ? int.tryParse(parts[2]) : null;
      Map<String, dynamic> account() =>
          accounts.firstWhere((a) => a['id'] == id);
      Map<String, dynamic> detail(String code) => {'detail': code};

      if (path == '/business-accounts/company-lookup') {
        final ico = options.queryParameters['ico'] as String;
        lookups.add(ico);
        return switch (ico) {
          _registryDown when !registryBack => jsonBody(
            503,
            detail('registry_unavailable'),
          ),
          _found || _taken || _registryDown => jsonBody(200, {
            'ico': ico,
            'name': 'Acme s.r.o.',
            'data_box_id': null,
          }),
          _badChecksum => jsonBody(422, detail('invalid_ico')),
          _ => jsonBody(404, detail('company_not_found')),
        };
      }
      if (options.method == 'GET') return jsonBody(200, accounts);
      if (options.method == 'POST' && path == '/business-accounts') {
        final body = options.data as Map;
        bodies.add(body);
        if (body['ico'] == _taken) {
          return jsonBody(409, detail('ico_already_registered'));
        }
        final created = {
          ...accountJson(
            7,
            'Acme s.r.o.',
            status: 'pending_verification',
            myRole: 'admin',
          ),
          'ico': body['ico'],
          'description': body['description'],
          'logo_url': body['logo_url'],
        };
        accounts.add(created);
        return jsonBody(201, created);
      }
      if (options.method == 'PATCH') {
        bodies.add(options.data);
        final updated = account()..addAll(options.data as Map<String, dynamic>);
        return jsonBody(200, updated);
      }
      switch (parts.last) {
        case 'verify':
          final code = (options.data as Map)['code'];
          if (code == _expiredCode) {
            return jsonBody(410, detail('code_expired'));
          }
          if (code != _goodCode) {
            return jsonBody(400, detail('invalid_code'));
          }
          account()['status'] = 'approved';
          return jsonBody(200, account());
        case 'resend-code':
          if (resends++ > 0) return jsonBody(429, detail('resend_too_soon'));
          return jsonBody(200, account());
        case 'activate':
          account()['is_active'] = true;
          return jsonBody(200, account());
      }
      return jsonBody(404, detail('unexpected'));
    });
  });

  Future<void> pump(
    WidgetTester tester, {
    String location = '/business',
  }) async {
    tester.view.physicalSize = const Size(393, 900) * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    int idOf(GoRouterState state) =>
        int.parse(state.pathParameters['accountId']!);
    router = GoRouter(
      initialLocation: location,
      routes: [
        GoRoute(
          path: '/rooms',
          builder: (_, _) => const Scaffold(body: Text('chat-list')),
        ),
        GoRoute(
          path: '/business',
          builder: (_, _) => BusinessAccountsPage(service: service),
          routes: [
            GoRoute(
              path: 'new',
              builder: (_, _) => BusinessAccountCreatePage(service: service),
            ),
            GoRoute(
              path: ':accountId',
              builder: (_, state) => BusinessAccountDetailPage(
                accountId: idOf(state),
                service: service,
              ),
              routes: [
                GoRoute(
                  path: 'verify',
                  builder: (_, state) => BusinessVerifyPage(
                    accountId: idOf(state),
                    service: service,
                  ),
                ),
                GoRoute(
                  path: 'verified',
                  builder: (_, state) => BusinessVerifiedPage(
                    accountId: idOf(state),
                    service: service,
                  ),
                ),
                GoRoute(
                  path: 'edit',
                  builder: (_, state) => BusinessAccountEditPage(
                    accountId: idOf(state),
                    service: service,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
    await tester.pumpWidget(
      Provider<MatrixState>.value(
        value: TestMatrixState(client: client),
        child: Builder(
          builder: (context) => MaterialApp.router(
            routerConfig: router,
            theme: FluffyThemes.buildTheme(context, Brightness.dark),
            localizationsDelegates: L10n.localizationsDelegates,
            supportedLocales: L10n.supportedLocales,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openCreate(WidgetTester tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('BusinessCreateButton')));
    await tester.pumpAndSettle();
  }

  Future<void> enterIco(WidgetTester tester, String ico) async {
    await tester.enterText(find.byKey(const Key('BusinessIcoField')), ico);
    await tester.pump();
    await tester.pump(BusinessAccountCreatePage.lookupDebounce);
    await tester.pumpAndSettle();
  }

  String lookupText(WidgetTester tester) => tester
      .widgetList<Text>(
        find.descendant(
          of: find.byKey(const Key('BusinessLookupState')),
          matching: find.byType(Text),
          matchRoot: true,
        ),
      )
      .map((t) => t.data ?? t.textSpan!.toPlainText())
      .join('\n');

  bool sendEnabled(WidgetTester tester) =>
      tester
          .widget<BusinessWideButton>(
            find.byKey(const Key('BusinessSendCodeButton')),
          )
          .onPressed !=
      null;

  group('create', () {
    testWidgets('looks the company up once 8 digits are in', (tester) async {
      await openCreate(tester);

      expect(find.text('Create a business account'), findsOneWidget);
      expect(
        lookupText(tester),
        'Enter your company ID to display company details.',
      );

      await tester.enterText(
        find.byKey(const Key('BusinessIcoField')),
        '2707435',
      );
      await tester.pump(BusinessAccountCreatePage.lookupDebounce);
      expect(lookups, isEmpty);

      await tester.enterText(find.byKey(const Key('BusinessIcoField')), _found);
      await tester.pump();
      expect(lookupText(tester), 'Looking up your company...');

      await tester.pump(BusinessAccountCreatePage.lookupDebounce);
      await tester.pumpAndSettle();
      expect(lookups, [_found]);
      expect(lookupText(tester), contains('Acme s.r.o.'));
      // No Data Box ID from the registry yet: no line for it.
      expect(find.textContaining('Data Box ID'), findsNothing);
    });

    testWidgets('only digits, at most eight', (tester) async {
      await openCreate(tester);

      await enterIco(tester, '27 07a4-358 99');

      expect(lookups, [_found]);
    });

    testWidgets('not found, a bad checksum and a registry outage', (
      tester,
    ) async {
      await openCreate(tester);

      await enterIco(tester, _notFound);
      expect(lookupText(tester), 'Company not found. Please check the ID.');
      // Asking again would not find it either.
      expect(find.byKey(const Key('BusinessLookupRetry')), findsNothing);

      await enterIco(tester, _badChecksum);
      expect(lookupText(tester), 'Company not found. Please check the ID.');
      expect(find.byKey(const Key('BusinessLookupRetry')), findsNothing);

      await enterIco(tester, _registryDown);
      expect(
        lookupText(tester),
        'The company registry is not available right now. Please try again '
        'later.',
      );
      expect(sendEnabled(tester), isFalse);
    });

    testWidgets('a failed lookup can be tried again', (tester) async {
      await openCreate(tester);
      await enterIco(tester, _registryDown);
      expect(find.byKey(const Key('BusinessLookupRetry')), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);

      registryBack = true;
      await tester.tap(find.byKey(const Key('BusinessLookupRetry')));
      await tester.pump();
      expect(lookupText(tester), 'Looking up your company...');
      await tester.pumpAndSettle();

      expect(lookups, [_registryDown, _registryDown]);
      expect(lookupText(tester), contains('Acme s.r.o.'));
      expect(find.byKey(const Key('BusinessLookupRetry')), findsNothing);
      await tester.tap(find.byKey(const Key('BusinessAuthorizedCheckbox')));
      await tester.pump();
      expect(sendEnabled(tester), isTrue);
    });

    testWidgets('submitting the field asks again after a failure', (
      tester,
    ) async {
      await openCreate(tester);
      await enterIco(tester, _registryDown);
      expect(lookups, [_registryDown]);

      registryBack = true;
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(lookups, [_registryDown, _registryDown]);
      expect(lookupText(tester), contains('Acme s.r.o.'));

      // Once found, submitting doesn't ask again.
      await tester.showKeyboard(find.byKey(const Key('BusinessIcoField')));
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(lookups, [_registryDown, _registryDown]);
    });

    testWidgets('the create call sends the checkbox value', (tester) async {
      await openCreate(tester);
      await enterIco(tester, _found);
      await tester.tap(find.byKey(const Key('BusinessAuthorizedCheckbox')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('BusinessSendCodeButton')));
      await tester.pumpAndSettle();
      expect((bodies.single as Map)['authorized'], isTrue);

      // The wrapper sends what it is given, not a fixed `true`.
      final created = TrustworkApiService.instance.createBusinessAccount(
        ico: _found,
        authorized: false,
      );
      await tester.pumpAndSettle();
      await created;
      expect((bodies.last as Map)['authorized'], isFalse);
    });

    testWidgets('sending needs a found company and the confirmation', (
      tester,
    ) async {
      await openCreate(tester);
      expect(sendEnabled(tester), isFalse);

      await tester.tap(find.byKey(const Key('BusinessAuthorizedCheckbox')));
      await tester.pump();
      expect(sendEnabled(tester), isFalse, reason: 'no company yet');

      await enterIco(tester, _notFound);
      expect(sendEnabled(tester), isFalse, reason: 'company not found');

      await enterIco(tester, _found);
      expect(sendEnabled(tester), isTrue);

      await tester.tap(find.byKey(const Key('BusinessAuthorizedCheckbox')));
      await tester.pump();
      expect(sendEnabled(tester), isFalse, reason: 'not confirmed');

      // Editing the IČO drops the found company.
      await tester.tap(find.byKey(const Key('BusinessAuthorizedCheckbox')));
      await enterIco(tester, '2707435');
      expect(sendEnabled(tester), isFalse);
    });

    testWidgets('the description counts up to 180', (tester) async {
      await openCreate(tester);

      expect(find.text('0/180'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('BusinessDescriptionField')),
        'We fix bikes',
      );
      await tester.pump();
      expect(find.text('12/180'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('BusinessDescriptionField')),
        'x' * 200,
      );
      await tester.pump();
      expect(find.text('180/180'), findsOneWidget);
    });

    testWidgets('an already registered company is said plainly', (
      tester,
    ) async {
      await openCreate(tester);
      await enterIco(tester, _taken);
      await tester.tap(find.byKey(const Key('BusinessAuthorizedCheckbox')));
      await tester.pump();

      await tester.tap(find.byKey(const Key('BusinessSendCodeButton')));
      await tester.pumpAndSettle();

      expect(
        find.text('This company already has a business account on Trustwork.'),
        findsOneWidget,
      );
      expect(find.byType(BusinessAccountCreatePage), findsOneWidget);
    });
  });

  testWidgets('create → verify → confirmation, and back skips the forms', (
    tester,
  ) async {
    await openCreate(tester);
    await enterIco(tester, _found);
    await tester.enterText(
      find.byKey(const Key('BusinessDescriptionField')),
      'We fix bikes',
    );
    await tester.tap(find.byKey(const Key('BusinessAuthorizedCheckbox')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('BusinessSendCodeButton')));
    await tester.pumpAndSettle();

    expect(requests, contains('POST /business-accounts'));
    expect(bodies.single, {
      'ico': _found,
      'description': 'We fix bikes',
      'authorized': true,
    });
    expect(find.text('Verify your company'), findsOneWidget);
    expect(find.byKey(const Key('BusinessVerifyCompany')), findsOneWidget);
    expect(find.text('Acme s.r.o.'), findsOneWidget);

    // Typed or pasted with dashes, spaces and small letters.
    await tester.enterText(
      find.byKey(const Key('BusinessCodeField')),
      'wa2-fs 593',
    );
    await tester.pump();
    for (final char in _goodCode.split('')) {
      expect(find.text(char), findsOneWidget);
    }
    await tester.tap(find.byKey(const Key('BusinessVerifyButton')));
    await tester.pumpAndSettle();

    expect(requests, contains('POST /business-accounts/7/verify'));
    expect(find.text('Your business account is ready'), findsOneWidget);
    expect(find.text('Verified successfully'), findsOneWidget);

    // The create and code screens were replaced: back is the list.
    router.pop();
    await tester.pumpAndSettle();
    expect(find.byType(BusinessAccountsPage), findsOneWidget);
    expect(find.byType(BusinessVerifyPage), findsNothing);
    expect(find.byType(BusinessAccountCreatePage), findsNothing);
  });

  testWidgets('confirmation: start using activates and opens the chats', (
    tester,
  ) async {
    accounts = [accountJson(7, 'Acme s.r.o.', myRole: 'admin')];
    await pump(tester, location: '/business/7/verified');

    await tester.tap(find.byKey(const Key('BusinessStartUsing')));
    await tester.pumpAndSettle();

    expect(requests, contains('POST /business-accounts/7/activate'));
    expect(service.active?.id, 7);
    expect(find.text('chat-list'), findsOneWidget);
  });

  testWidgets('confirmation: Done opens the account detail', (tester) async {
    accounts = [accountJson(7, 'Acme s.r.o.', myRole: 'admin')];
    await pump(tester, location: '/business/7/verified');

    await tester.tap(find.byKey(const Key('BusinessVerifiedDone')));
    await tester.pumpAndSettle();

    expect(find.byType(BusinessAccountDetailPage), findsOneWidget);
    expect(find.byType(BusinessVerifiedPage), findsNothing);
    expect(requests.where((r) => r.contains('activate')), isEmpty);
  });

  group('verify', () {
    setUp(
      () => accounts = [
        accountJson(
          7,
          'Acme s.r.o.',
          status: 'pending_verification',
          myRole: 'admin',
        ),
      ],
    );

    testWidgets('a wrong code turns the boxes red and says so', (tester) async {
      await pump(tester, location: '/business/7/verify');

      expect(
        tester
            .widget<BusinessWideButton>(
              find.byKey(const Key('BusinessVerifyButton')),
            )
            .onPressed,
        isNull,
        reason: 'needs all eight characters',
      );

      await tester.enterText(
        find.byKey(const Key('BusinessCodeField')),
        'WA2FS594',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('BusinessVerifyButton')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('BusinessCodeError')), findsOneWidget);
      expect(find.text('Incorrect code. Please try again.'), findsOneWidget);
      expect(find.byType(BusinessVerifyPage), findsOneWidget);

      // Correcting the code clears the error.
      await tester.enterText(
        find.byKey(const Key('BusinessCodeField')),
        'WA2FS59',
      );
      await tester.pump();
      expect(find.byKey(const Key('BusinessCodeError')), findsNothing);
    });

    testWidgets('an expired code says to ask for a new one', (tester) async {
      await pump(tester, location: '/business/7/verify');

      await tester.enterText(
        find.byKey(const Key('BusinessCodeField')),
        _expiredCode,
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('BusinessVerifyButton')));
      await tester.pumpAndSettle();

      expect(
        find.text('This code has expired. Please request a new one.'),
        findsOneWidget,
      );
    });

    testWidgets('resend: a new code, then too soon', (tester) async {
      await pump(tester, location: '/business/7/verify');

      await tester.tap(find.byKey(const Key('BusinessResendCode')));
      await tester.pumpAndSettle();
      expect(requests, contains('POST /business-accounts/7/resend-code'));
      expect(
        find.text("A new code is on its way to your company's Data Box."),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('BusinessResendCode')));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'A new code can be requested once every 10 minutes. Please try '
          'again later.',
        ),
        findsOneWidget,
      );
    });
  });

  group('edit', () {
    Map<String, dynamic> admin({String? ico = _found}) => {
      ...accountJson(1, 'Acme s.r.o.', myRole: 'admin'),
      'description': 'We fix bikes',
      'logo_url': 'mxc://server/logo',
      'ico': ico,
    };

    Future<void> openEdit(WidgetTester tester) async {
      await pump(tester, location: '/business/1');
      await tester.tap(find.byKey(const Key('BusinessEditButton')));
      await tester.pumpAndSettle();
    }

    testWidgets('shows the registry details read-only', (tester) async {
      accounts = [admin()];
      await openEdit(tester);

      expect(find.text('Edit business info'), findsOneWidget);
      expect(
        find.text('Acme s.r.o.\nCompany ID (IČO): $_found', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('12/180'), findsOneWidget);
      expect(find.byKey(const Key('BusinessEditLogo')), findsOneWidget);
      // Nothing to confirm on an account that is already verified.
      expect(find.byKey(const Key('BusinessAuthorizedCheckbox')), findsNothing);
      // Let the logo's media lookup time out.
      await tester.pump(const Duration(seconds: 11));
    });

    testWidgets('an older account without an IČO shows its name only', (
      tester,
    ) async {
      accounts = [admin(ico: null)];
      await openEdit(tester);

      expect(
        tester
            .widget<Text>(find.byKey(const Key('BusinessEditDetails')))
            .textSpan!
            .toPlainText(),
        'Acme s.r.o.',
      );
    });

    testWidgets('saves only the description that changed', (tester) async {
      accounts = [admin()];
      await openEdit(tester);

      await tester.enterText(
        find.byKey(const Key('BusinessDescriptionField')),
        'We fix cars',
      );
      await tester.tap(find.byKey(const Key('BusinessSaveChanges')));
      await tester.pumpAndSettle();

      expect(bodies.single, {'description': 'We fix cars'});
      expect(find.byType(BusinessAccountEditPage), findsNothing);
      expect(find.byType(BusinessAccountDetailPage), findsOneWidget);
      expect(find.text('Changes saved'), findsOneWidget);
    });

    testWidgets('an emptied description is cleared with null', (tester) async {
      accounts = [admin()];
      await openEdit(tester);

      await tester.enterText(
        find.byKey(const Key('BusinessDescriptionField')),
        '  ',
      );
      await tester.tap(find.byKey(const Key('BusinessSaveChanges')));
      await tester.pumpAndSettle();

      expect(bodies.single, {'description': null});
    });

    testWidgets('an older claim over the limit must be shortened to save', (
      tester,
    ) async {
      accounts = [
        {...admin(), 'description': 'x' * 220},
      ];
      await openEdit(tester);

      Text counter() => tester.widget<Text>(
        find.byKey(const Key('BusinessDescriptionCounter')),
      );
      bool saveEnabled() =>
          tester
              .widget<BusinessWideButton>(
                find.byKey(const Key('BusinessSaveChanges')),
              )
              .onPressed !=
          null;
      String fieldText() => tester
          .widget<TextField>(
            find.descendant(
              of: find.byKey(const Key('BusinessDescriptionField')),
              matching: find.byType(TextField),
            ),
          )
          .controller!
          .text;

      // Loaded whole, counted red, with a hint; save is off.
      expect(fieldText(), 'x' * 220);
      expect(counter().data, '220/180');
      expect(counter().style!.color, BusinessFormColors.codeError);
      expect(
        find.text('Too long. Please shorten it to 180 characters.'),
        findsOneWidget,
      );
      expect(saveEnabled(), isFalse);

      // Deleting one character keeps the rest (no cut to 180) ...
      await tester.enterText(
        find.byKey(const Key('BusinessDescriptionField')),
        'x' * 219,
      );
      await tester.pump();
      expect(fieldText(), 'x' * 219);
      expect(counter().data, '219/180');
      expect(saveEnabled(), isFalse);

      // ... and it can't grow back.
      await tester.enterText(
        find.byKey(const Key('BusinessDescriptionField')),
        'x' * 225,
      );
      await tester.pump();
      expect(fieldText(), 'x' * 219);

      // Shortened to the limit: plain counter, no hint, save is on.
      await tester.enterText(
        find.byKey(const Key('BusinessDescriptionField')),
        'x' * 180,
      );
      await tester.pump();
      expect(counter().data, '180/180');
      expect(counter().style!.color, BusinessFormColors.input);
      expect(find.byKey(const Key('BusinessDescriptionTooLong')), findsNothing);
      expect(saveEnabled(), isTrue);

      await tester.tap(find.byKey(const Key('BusinessSaveChanges')));
      await tester.pumpAndSettle();
      expect(bodies.single, {'description': 'x' * 180});
    });

    testWidgets('nothing changed: save sends nothing, discard leaves', (
      tester,
    ) async {
      accounts = [admin()];
      await openEdit(tester);

      await tester.tap(find.byKey(const Key('BusinessSaveChanges')));
      await tester.pumpAndSettle();
      expect(requests.where((r) => r.startsWith('PATCH')), isEmpty);
      expect(find.byType(BusinessAccountDetailPage), findsOneWidget);

      await tester.tap(find.byKey(const Key('BusinessEditButton')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('BusinessDescriptionField')),
        'Not kept',
      );
      await tester.tap(find.byKey(const Key('BusinessDiscardChanges')));
      await tester.pumpAndSettle();
      expect(requests.where((r) => r.startsWith('PATCH')), isEmpty);
      expect(find.byType(BusinessAccountEditPage), findsNothing);
    });
  });
}
