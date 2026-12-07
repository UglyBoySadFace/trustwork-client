// ignore_for_file: file_names

import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:api_client/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix/matrix.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/business_accounts/business_account_detail_page.dart';
import 'package:fluffychat/pages/business_accounts/business_accounts_page.dart';
import 'package:fluffychat/pages/business_accounts/business_add_member_page.dart';
import 'package:fluffychat/pages/business_accounts/business_member_page.dart';
import 'package:fluffychat/pages/business_accounts/business_members_page.dart';
import 'package:fluffychat/pages/business_accounts/business_widgets.dart';
import 'package:fluffychat/pages/dialer/view_model/caller_identity_view_model.dart';
import 'package:fluffychat/pages/dialer/widgets/incoming_call_view.dart';
import 'package:fluffychat/utils/business/business_accounts_service.dart';
import 'package:fluffychat/utils/contacts/contacts_cache.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/widgets/layouts/trustwork_background.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/trustwork/message_box.dart';
import '../business/business_accounts_service_test.dart' show accountJson;
import '../utils/test_client.dart';
import '../utils/trustwork_test_helpers.dart';

/// Goldens of the Business accounts frames refined on 2026-12-07
/// (`design/figma-business/business-1207/`), rendered 1:1 with the design
/// PNGs: 393 logical px wide at a device pixel ratio of 1, under the
/// frames' 50pt status bar.
///
/// Expected differences from the design PNGs, on purpose:
/// - WhatsApp-sized rows and nav bar (Debugging 02): row text 16.5/14
///   instead of 11/9, 52pt list avatars/logos, a 60pt nav bar;
/// - no company logo uploaded: the building placeholder instead of the
///   designer's sample logo; initials instead of photos/astronauts;
/// - the communication lists (and "[#] Calls, [#] Chats") are left out —
///   the server can't see them (E2EE) — with the work-in-progress line;
/// - no status bar, no bottom tab bar (the screens open over the tab).
const _frame = Size(393, 1088);
const _callFrame = Size(393, 852);
const _statusBar = 50.0;

const _me = '@test:fakeServer.notExisting';
const _vopicak = '@u420776836170:trustwork.onmatrix.chat';

Map<String, dynamic> _member(
  String mxid,
  String name, {
  String role = 'regular',
  String status = 'joined',
}) => {
  'matrix_user_id': mxid,
  'display_name': name,
  'role': role,
  'status': status,
  'invited_at': '2025-08-18T09:30:00Z',
  'joined_at': status == 'joined' ? '2025-08-20T10:00:00Z' : null,
};

final _members = [
  _member('@u420111222333:s', 'Ten Velkej Vopičák', status: 'invited'),
  _member(_me, 'Ada Admin', role: 'admin'),
  _member(_vopicak, 'Ten Velkej Vopičák'),
  _member('@u420444555666:s', 'Jméno Příjmení'),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Client client;
  late List<Map<String, dynamic>> accounts;

  setUpAll(() async => client = await prepareTestClient(loggedIn: true));

  setUp(() {
    accounts = [];
    mockSecureStorage();
    TrustworkApiService.instance.dio.httpClientAdapter = MockAdapter((
      options,
    ) async {
      if (options.path.endsWith('/members')) return jsonBody(200, _members);
      return jsonBody(200, accounts);
    });
  });

  Future<void> pumpBusiness(
    WidgetTester tester,
    String location, {
    Size frame = _frame,
  }) async {
    SharedPreferences.setMockInitialValues({
      ContactsCache.storageKey: jsonEncode({
        _vopicak: 'Ten Velkej Vopičák',
        '@u420777888999:s': 'Moudrý Sova',
        '@u420123123123:s': 'Velký Medvěd',
        '@u420321321321:s': 'Rychlý Ježek',
      }),
    });
    final prefs = await tester.runAsync(SharedPreferences.getInstance);
    final state = TestMatrixState(client: client, store: prefs)
      ..contactsCache.loadFromStore(prefs!);
    final service = BusinessAccountsService.forTesting();

    tester.view.physicalSize = frame;
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: _statusBar);
    addTearDown(tester.view.reset);

    final members = [
      for (final json in _members)
        standardSerializers.deserializeWith(BusinessMember.serializer, json)!,
    ];
    final router = GoRouter(
      initialLocation: location,
      routes: [
        GoRoute(
          path: businessAccountsPath,
          builder: (_, _) => BusinessAccountsPage(service: service),
          routes: [
            GoRoute(
              path: ':id',
              builder: (_, s) => BusinessAccountDetailPage(
                accountId: int.parse(s.pathParameters['id']!),
                service: service,
              ),
              routes: [
                GoRoute(
                  path: 'people',
                  builder: (_, _) => BusinessMembersPage(
                    accountId: 1,
                    loadMembers: (_) async => members,
                  ),
                  routes: [
                    GoRoute(
                      path: 'add',
                      builder: (_, _) =>
                          const BusinessAddMemberPage(accountId: 1),
                    ),
                    GoRoute(
                      path: 'member',
                      builder: (_, _) => BusinessMemberPage(
                        accountId: 1,
                        matrixUserId: '@u420444555666:s',
                        initial: members.last,
                      ),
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
      Provider<MatrixState>.value(
        value: state,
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
    // Not pumpAndSettle: the search field's cursor blinks forever.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> golden(WidgetTester tester, String name) => expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/business-1207--$name.png'),
  );

  testWidgets('list (1569:29175 v1 ALL)', (tester) async {
    accounts = [
      accountJson(4, 'Bussiness name 4', myStatus: 'invited'),
      accountJson(5, 'Bussiness name 5', myStatus: 'invited'),
      accountJson(1, 'Bussiness name 1', myRole: 'admin'),
      accountJson(2, 'Bussiness name 2', myRole: 'admin', status: 'pending'),
      accountJson(3, 'Bussiness name 3'),
    ];
    await pumpBusiness(tester, businessAccountsPath);
    await golden(tester, 'list');
  });

  testWidgets('list, none (1578:4142 v0 NONE)', (tester) async {
    await pumpBusiness(tester, businessAccountsPath);
    await golden(tester, 'list-none');
  });

  testWidgets('admin detail (1585:25905)', (tester) async {
    accounts = [accountJson(1, 'Bussiness name 1', myRole: 'admin')];
    await pumpBusiness(tester, '$businessAccountsPath/1');
    await golden(tester, 'admin');
  });

  testWidgets('regular detail (1579:25540)', (tester) async {
    accounts = [accountJson(3, 'Bussiness name 3')];
    await pumpBusiness(tester, '$businessAccountsPath/3');
    await golden(tester, 'regular');
  });

  testWidgets('regular detail, switched (1625:26199)', (tester) async {
    accounts = [accountJson(3, 'Bussiness name 3', isActive: true)];
    await pumpBusiness(tester, '$businessAccountsPath/3');
    expect(find.text('Switch to personal account'), findsOneWidget);
  });

  testWidgets('people (1594:24944)', (tester) async {
    accounts = [accountJson(1, 'Bussiness name 1', myRole: 'admin')];
    await pumpBusiness(tester, '$businessAccountsPath/1/people');
    await golden(tester, 'people');
  });

  testWidgets('member detail (1599:25484)', (tester) async {
    accounts = [accountJson(1, 'Bussiness name 1', myRole: 'admin')];
    await pumpBusiness(tester, '$businessAccountsPath/1/people/member');
    await golden(tester, 'member');
  });

  testWidgets('adding a user (1619:25197)', (tester) async {
    accounts = [accountJson(1, 'Bussiness name 1', myRole: 'admin')];
    await pumpBusiness(tester, '$businessAccountsPath/1/people/add');
    await golden(tester, 'add-user');
  });

  testWidgets('business call (1583:25814)', (tester) async {
    tester.view.physicalSize = _callFrame;
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: _statusBar);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Builder(
        builder: (context) => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: FluffyThemes.buildTheme(context, Brightness.dark),
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          home: TrustworkBackground(
            child: Scaffold(
              backgroundColor: Colors.transparent,
              body: IncomingCallView(
                identity: const CallerIdentity(
                  peerMxid: _vopicak,
                  name: 'Name Surname',
                  trustworkId: '420 776 836 170',
                  isContact: false,
                  isOutgoing: false,
                  business: ContactBusiness(
                    id: 7,
                    name: 'Long Company Name',
                    description:
                        'Company description - can be an advertising claim '
                        'or a slogan',
                  ),
                ),
                sharedData: SharedData((b) => b..country = 'Czech Republic'),
                onDecline: () {},
                onAnswer: () {},
                onMessage: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await golden(tester, 'call');
  });

  testWidgets('message box, logo sheets (1611:4307, 1716:5279, 1718:5302)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Builder(
        builder: (context) => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: FluffyThemes.buildTheme(context, Brightness.dark),
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          home: const Scaffold(
            backgroundColor: Colors.black,
            body: Column(
              children: [
                SizedBox(height: 8),
                MessageBox(
                  title: 'Decline business account',
                  message:
                      'Are you sure you want to decline the invitation to the '
                      'business account of [name of the company]?',
                  okLabel: 'OK',
                  cancelLabel: 'Cancel',
                ),
                BusinessLogoSheet(),
                BusinessRemoveLogoSheet(),
              ],
            ),
          ),
        ),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await golden(tester, 'dialogs');
    await tester.pump(const Duration(seconds: 1));
  });
}
