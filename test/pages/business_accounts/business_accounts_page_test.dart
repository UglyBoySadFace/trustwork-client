import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix/matrix.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/business_accounts/business_account_detail_page.dart';
import 'package:fluffychat/pages/business_accounts/business_accounts_page.dart';
import 'package:fluffychat/pages/business_accounts/switch_business_account.dart';
import 'package:fluffychat/utils/business/business_accounts_service.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/trustwork/message_box.dart';
import '../../business/business_accounts_service_test.dart' show accountJson;
import '../../utils/test_client.dart';
import '../../utils/trustwork_test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Client client;
  late List<Map<String, dynamic>> accounts;
  late List<String> requests;
  late BusinessAccountsService service;

  setUpAll(() async => client = await prepareTestClient(loggedIn: true));

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    mockSecureStorage();
    requests = [];
    accounts = [];
    service = BusinessAccountsService.forTesting();
    TrustworkApiService.instance.dio.httpClientAdapter = MockAdapter((
      options,
    ) async {
      requests.add('${options.method} ${options.path}');
      final parts = options.path.split('/');
      final id = parts.length > 2 ? int.tryParse(parts[2]) : null;
      Map<String, dynamic> account() =>
          accounts.firstWhere((a) => a['id'] == id);
      if (options.method == 'GET') return jsonBody(200, accounts);
      if (options.path.endsWith('/deactivate')) {
        for (final a in accounts) {
          a['is_active'] = false;
        }
        return jsonBody(204, '');
      }
      switch (parts.last) {
        case 'join':
          account()['my_status'] = 'joined';
          return jsonBody(200, account());
        case 'activate':
          account()['is_active'] = true;
          return jsonBody(200, account());
        case 'review-request':
          return jsonBody(200, account());
        case 'decline' || 'leave':
          accounts.removeWhere((a) => a['id'] == id);
          return jsonBody(204, '');
      }
      if (options.method == 'DELETE') {
        accounts.removeWhere((a) => a['id'] == id);
        return jsonBody(204, '');
      }
      return jsonBody(404, <String, dynamic>{'detail': 'unexpected'});
    });
  });

  Future<void> pump(
    WidgetTester tester, {
    String location = '/business',
  }) async {
    tester.view.physicalSize = const Size(393, 852) * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: location,
      routes: [
        GoRoute(
          path: '/home',
          builder: (_, _) => Scaffold(
            body: const Text('home'),
            bottomNavigationBar: BusinessActiveBanner(service: service),
          ),
        ),
        GoRoute(
          path: '/business',
          builder: (_, _) => BusinessAccountsPage(service: service),
          routes: [
            GoRoute(
              path: 'new',
              builder: (_, _) => const Scaffold(body: Text('create-page')),
            ),
            GoRoute(
              path: ':accountId',
              builder: (_, state) => BusinessAccountDetailPage(
                accountId: int.parse(state.pathParameters['accountId']!),
                service: service,
              ),
              routes: [
                GoRoute(
                  path: 'people',
                  builder: (_, _) => const Scaffold(body: Text('people-page')),
                ),
                GoRoute(
                  path: 'verify',
                  builder: (_, state) => Scaffold(
                    body: Text(
                      'verify-page ${state.pathParameters['accountId']}',
                    ),
                  ),
                ),
                GoRoute(
                  path: 'edit',
                  builder: (_, state) => Scaffold(
                    body: Text(
                      'edit-page ${state.pathParameters['accountId']}',
                    ),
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

  testWidgets('no accounts: explains and offers to create one', (tester) async {
    await pump(tester);

    expect(find.byKey(const Key('BusinessAccountsEmpty')), findsOneWidget);
    expect(find.text('INVITATIONS TO BUSINESS ACCOUNTS'), findsNothing);

    await tester.tap(find.byKey(const Key('BusinessCreateButton')));
    await tester.pumpAndSettle();
    expect(find.text('create-page'), findsOneWidget);
  });

  testWidgets('lists invitations and linked accounts with their state', (
    tester,
  ) async {
    accounts = [
      accountJson(1, 'Admin Co', myRole: 'admin'),
      accountJson(2, 'Pending Co', status: 'pending', myRole: 'admin'),
      accountJson(3, 'Inviting Co', myStatus: 'invited'),
      accountJson(5, 'Member Co', isActive: true),
    ];

    await pump(tester);

    expect(find.byKey(const Key('BusinessAccountsEmpty')), findsNothing);
    expect(find.text('INVITATIONS TO BUSINESS ACCOUNTS'), findsOneWidget);
    expect(find.byKey(const ValueKey('BusinessInvitation-3')), findsOneWidget);
    expect(find.text('You have admin privileges'), findsOneWidget);
    expect(find.text('Being reviewed'), findsOneWidget);
    expect(find.text('You are a regular user'), findsOneWidget);
    // The account in use is marked.
    expect(find.text('IN USE'), findsOneWidget);
  });

  testWidgets('accepting an invitation moves it to linked accounts', (
    tester,
  ) async {
    accounts = [accountJson(3, 'Inviting Co', myStatus: 'invited')];
    await pump(tester);

    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();

    expect(requests, contains('POST /business-accounts/3/join'));
    expect(find.byKey(const ValueKey('BusinessInvitation-3')), findsNothing);
    expect(find.byKey(const ValueKey('BusinessLinked-3')), findsOneWidget);
  });

  testWidgets('declining asks first, and only then declines', (tester) async {
    accounts = [accountJson(3, 'Inviting Co', myStatus: 'invited')];
    await pump(tester);

    await tester.tap(find.text('Decline'));
    await tester.pumpAndSettle();
    expect(find.text('Decline business account'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(requests.where((r) => r.contains('decline')), isEmpty);
    expect(find.byKey(const ValueKey('BusinessInvitation-3')), findsOneWidget);

    await tester.tap(find.text('Decline'));
    await tester.pumpAndSettle();
    // The Message Box confirms with "OK" (Figma 1611:4307).
    await tester.tap(find.byKey(const Key('MessageBoxOk')));
    await tester.pumpAndSettle();

    expect(requests, contains('POST /business-accounts/3/decline'));
    expect(find.byKey(const Key('BusinessAccountsEmpty')), findsOneWidget);
  });

  testWidgets('admin detail: manage rows, cancel sits last', (tester) async {
    accounts = [accountJson(1, 'Admin Co', myRole: 'admin')];
    await pump(tester, location: '/business/1');

    expect(find.text('Business account detail'), findsOneWidget);
    expect(find.text('People in the account (2)'), findsOneWidget);
    expect(find.byKey(const Key('BusinessLeaveLink')), findsNothing);
    final transfer = tester.getTopLeft(find.text('Transfer admin privileges'));
    final cancel = tester.getTopLeft(find.text('Cancel business account'));
    expect(cancel.dy, greaterThan(transfer.dy));

    await tester.tap(find.byKey(const Key('BusinessPeopleRow')));
    await tester.pumpAndSettle();
    expect(find.text('people-page'), findsOneWidget);
  });

  testWidgets('admin detail: Edit opens the edit screen', (tester) async {
    accounts = [accountJson(1, 'Admin Co', myRole: 'admin')];
    await pump(tester, location: '/business/1');

    expect(find.text('EDIT BUSINESS INFO'), findsOneWidget);

    await tester.tap(find.byKey(const Key('BusinessEditButton')));
    await tester.pumpAndSettle();
    expect(find.text('edit-page 1'), findsOneWidget);
  });

  testWidgets('admin detail: transfer admin is a work-in-progress notice', (
    tester,
  ) async {
    accounts = [accountJson(1, 'Admin Co', myRole: 'admin')];
    await pump(tester, location: '/business/1');

    await tester.tap(find.text('Transfer admin privileges'));
    await tester.pumpAndSettle();

    expect(find.byType(MessageBox), findsOneWidget);
    expect(
      find.text(
        'This awesome feature will be available in the fully fledged '
        'version of Trustwork.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('MessageBoxOk')));
    await tester.pumpAndSettle();
    expect(find.byType(MessageBox), findsNothing);
    expect(requests.where((r) => r.startsWith('POST')), isEmpty);
  });

  testWidgets('regular detail: switch in and back, no admin controls', (
    tester,
  ) async {
    accounts = [accountJson(5, 'Member Co')];
    await pump(tester, location: '/business/5');

    expect(find.byKey(const Key('BusinessPeopleRow')), findsNothing);
    expect(find.byKey(const Key('BusinessEditName')), findsNothing);
    expect(find.byKey(const Key('BusinessLeaveLink')), findsOneWidget);
    expect(find.byKey(const Key('BusinessEditButton')), findsNothing);
    expect(find.text('Switch to business account'), findsOneWidget);

    await tester.tap(find.byKey(const Key('BusinessSwitchButton')));
    await tester.pumpAndSettle();

    expect(requests, contains('POST /business-accounts/5/activate'));
    expect(service.active?.id, 5);
    expect(find.text('Switch to personal account'), findsOneWidget);

    await tester.tap(find.byKey(const Key('BusinessSwitchButton')));
    await tester.pumpAndSettle();

    expect(requests, contains('POST /business-accounts/deactivate'));
    expect(service.active, isNull);
  });

  testWidgets('pending application: review notice, cancel after confirming', (
    tester,
  ) async {
    accounts = [
      accountJson(2, 'Pending Co', status: 'pending', myRole: 'admin'),
    ];
    await pump(tester, location: '/business/2');

    expect(find.byKey(const Key('BusinessReviewNotice')), findsOneWidget);
    // Not usable until approved.
    expect(find.byKey(const Key('BusinessSwitchButton')), findsNothing);
    expect(find.byKey(const Key('BusinessPeopleRow')), findsNothing);

    await tester.tap(find.byKey(const Key('BusinessCancelApplication')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yes, cancel'));
    await tester.pumpAndSettle();

    expect(requests, contains('DELETE /business-accounts/2'));
    expect(accounts, isEmpty);
  });

  testWidgets('pending application: the admin can have the request re-sent', (
    tester,
  ) async {
    accounts = [
      accountJson(2, 'Pending Co', status: 'pending', myRole: 'admin'),
    ];
    await pump(tester, location: '/business/2');

    await tester.tap(find.byKey(const Key('BusinessResendReview')));
    await tester.pumpAndSettle();

    expect(requests, contains('POST /business-accounts/2/review-request'));
    expect(find.text('The request was sent again'), findsOneWidget);
  });

  testWidgets('awaiting its code: the list says so and a tap reopens the '
      'code screen', (tester) async {
    accounts = [
      accountJson(
        4,
        'Fresh Co',
        status: 'pending_verification',
        myRole: 'admin',
      ),
    ];
    await pump(tester);

    expect(find.text('Waiting for verification code'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('BusinessLinked-4')));
    await tester.pumpAndSettle();
    expect(find.text('verify-page 4'), findsOneWidget);
  });

  testWidgets('awaiting its code: the detail offers to enter it', (
    tester,
  ) async {
    accounts = [
      accountJson(
        4,
        'Fresh Co',
        status: 'pending_verification',
        myRole: 'admin',
      ),
    ];
    await pump(tester, location: '/business/4');

    expect(
      find.text(
        "Enter the verification code sent to your company's Data Box to "
        'finish setting up this account.',
      ),
      findsOneWidget,
    );
    // Not a staff review: nothing to re-send.
    expect(find.byKey(const Key('BusinessResendReview')), findsNothing);
    expect(find.byKey(const Key('BusinessSwitchButton')), findsNothing);

    await tester.tap(find.byKey(const Key('BusinessEnterCode')));
    await tester.pumpAndSettle();
    expect(find.text('verify-page 4'), findsOneWidget);
  });

  testWidgets('the indicator shows only while a business account is in use', (
    tester,
  ) async {
    accounts = [accountJson(5, 'Member Co')];
    await pump(tester, location: '/home');
    // Real async (HTTP mock + storage channel): outside the fake-async zone.
    await tester.runAsync(service.refresh);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('BusinessActiveBanner')), findsNothing);

    await tester.runAsync(() => service.activate(5));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('BusinessActiveBanner')), findsOneWidget);
    expect(
      find.text('You are using the business account Member Co'),
      findsOneWidget,
    );

    await tester.tap(find.text('Switch back'));
    await tester.pumpAndSettle();

    expect(service.active, isNull);
    expect(find.byKey(const Key('BusinessActiveBanner')), findsNothing);
  });
}
