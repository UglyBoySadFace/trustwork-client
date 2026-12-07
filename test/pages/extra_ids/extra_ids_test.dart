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
import 'package:fluffychat/pages/extra_ids/extra_id_form_page.dart';
import 'package:fluffychat/pages/extra_ids/extra_id_widgets.dart';
import 'package:fluffychat/pages/extra_ids/extra_ids_page.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/widgets/matrix.dart';
import '../../utils/test_client.dart';
import '../../utils/trustwork_test_helpers.dart';

const _base = '420200000002';
const _picture = 'mxc://trustwork.onmatrix.chat/picture1';

Map<String, dynamic> _extraIdJson(
  int id,
  int number,
  String label, {
  String? note,
  String? pictureUrl,
}) => {
  'id': id,
  'number': number,
  'extra_id': '$_base${number.toString().padLeft(2, '0')}',
  'label': label,
  'note': note,
  'picture_url': pictureUrl,
  'created_at': '2026-12-07T12:00:00Z',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Client client;
  late List<Map<String, dynamic>> extraIds;
  late List<String> requests;
  late List<Map<String, dynamic>> bodies;

  setUpAll(() async => client = await prepareTestClient(loggedIn: true));

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    mockSecureStorage();
    requests = [];
    bodies = [];
    extraIds = [];
    TrustworkApiService.instance.dio.httpClientAdapter = MockAdapter((
      options,
    ) async {
      requests.add('${options.method} ${options.path}');
      final data = options.data;
      final body = data is String
          ? jsonDecode(data) as Map<String, dynamic>
          : (data as Map?)?.cast<String, dynamic>();
      if (body != null) bodies.add(body);
      final id = int.tryParse(options.path.split('/').last);
      switch (options.method) {
        case 'GET':
          return jsonBody(200, extraIds);
        case 'POST':
          final created = _extraIdJson(
            extraIds.length + 10,
            extraIds.length + 1,
            body!['label'] as String,
            note: body['note'] as String?,
            pictureUrl: body['picture_url'] as String?,
          );
          extraIds.add(created);
          return jsonBody(201, created);
        case 'PATCH':
          final row = extraIds.firstWhere((e) => e['id'] == id);
          row.addAll({
            for (final key in ['label', 'note', 'picture_url'])
              if (body!.containsKey(key)) key: body[key],
          });
          return jsonBody(200, row);
        case 'DELETE':
          extraIds.removeWhere((e) => e['id'] == id);
          return jsonBody(204, '');
      }
      return jsonBody(404, <String, dynamic>{'detail': 'unexpected'});
    });
  });

  Future<void> pump(
    WidgetTester tester, {
    String location = extraIdsPath,
    Future<String?> Function(BuildContext)? pickPicture,
  }) async {
    tester.view.physicalSize = const Size(393, 852) * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: location,
      routes: [
        GoRoute(
          path: extraIdsPath,
          builder: (_, _) => const ExtraIdsPage(),
          routes: [
            GoRoute(
              path: 'new',
              builder: (_, _) => ExtraIdFormPage(pickPicture: pickPicture),
            ),
            GoRoute(
              path: ':extraId',
              builder: (_, state) => ExtraIdFormPage(
                extraId: int.parse(state.pathParameters['extraId']!),
                initial: state.extra as ExtraId?,
                pickPicture: pickPicture,
              ),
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

  /// The fake `mxc://` picture never downloads, so [MxcImage] leaves a retry
  /// timer behind; unmount and let it fire.
  Future<void> drainPictureRetries(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  bool enabled(WidgetTester tester, Key key) =>
      tester
          .widget<InkWell>(
            find.descendant(
              of: find.byKey(key),
              matching: find.byType(InkWell),
            ),
          )
          .onTap !=
      null;

  test(
    'Extra ID number splits into the Trustwork number and a bold suffix',
    () {
      expect(splitExtraId('42020000000201'), ('420 200 000 002', '01'));
      expect(formatExtraId('42020000000299'), '420 200 000 002 99');
      expect(formatExtraIdNumber(7), '07');
    },
  );

  testWidgets('empty list: create one, then it is listed', (tester) async {
    await pump(tester);

    expect(find.text('Extra IDs'), findsOneWidget);
    expect(find.text('YOUR EXTRA IDS'), findsOneWidget);
    expect(find.byKey(const Key('ExtraIdEdit')), findsNothing);

    await tester.tap(find.byKey(const Key('ExtraIdCreateButton')));
    await tester.pumpAndSettle();
    expect(find.text('New Extra ID'), findsOneWidget);
    expect(find.byKey(const Key('ExtraIdDelete')), findsNothing);
    // Generate stays off until there is a label.
    expect(find.text('0/100'), findsOneWidget);
    expect(enabled(tester, const Key('ExtraIdSubmitButton')), isFalse);

    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('ExtraIdLabelField')),
        matching: find.byType(TextField),
      ),
      '  Selling my car ',
    );
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('ExtraIdNoteField')),
        matching: find.byType(TextField),
      ),
      'Sbazar',
    );
    await tester.pump();
    expect(enabled(tester, const Key('ExtraIdSubmitButton')), isTrue);
    await tester.tap(find.byKey(const Key('ExtraIdSubmitButton')));
    await tester.pumpAndSettle();

    expect(requests, contains('POST /me/extra-ids'));
    expect(bodies.last, {'label': 'Selling my car', 'note': 'Sbazar'});
    // Back on the list, which reloaded.
    expect(find.text('New Extra ID'), findsNothing);
    expect(requests.where((r) => r == 'GET /me/extra-ids'), hasLength(2));
    expect(find.text('Selling my car'), findsOneWidget);
    expect(find.text('01'), findsOneWidget);
    expect(find.byKey(const Key('ExtraIdEdit')), findsOneWidget);
  });

  testWidgets('edit: header shows the number, save sends the whole form', (
    tester,
  ) async {
    extraIds = [_extraIdJson(5, 1, 'Selling my car', note: 'Sbazar')];
    await pump(tester);

    await tester.tap(find.byKey(const Key('ExtraIdEdit')));
    await tester.pumpAndSettle();

    expect(find.text('Edit Extra ID'), findsOneWidget);
    expect(find.text('EXTRA ID'), findsOneWidget);
    expect(find.bySemanticsLabel('420 200 000 002 01'), findsWidgets);
    expect(find.text('Selling my car'), findsOneWidget);
    expect(find.text('Sbazar'), findsOneWidget);

    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('ExtraIdLabelField')),
        matching: find.byType(TextField),
      ),
      'Airbnb flat',
    );
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('ExtraIdNoteField')),
        matching: find.byType(TextField),
      ),
      '',
    );
    await tester.tap(find.byKey(const Key('ExtraIdSubmitButton')));
    await tester.pumpAndSettle();

    expect(requests, contains('PATCH /me/extra-ids/5'));
    expect(bodies.last, {
      'label': 'Airbnb flat',
      'note': null,
      'picture_url': null,
    });
    expect(find.text('Airbnb flat'), findsOneWidget);
    expect(find.text('Sbazar'), findsNothing);
  });

  testWidgets('delete asks first, and only then deletes', (tester) async {
    extraIds = [_extraIdJson(5, 1, 'Selling my car')];
    await pump(tester);
    await tester.tap(find.byKey(const Key('ExtraIdEdit')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('ExtraIdDelete')));
    await tester.tap(find.byKey(const Key('ExtraIdDelete')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Once deleted, this ID can no longer be used'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(requests.where((r) => r.startsWith('DELETE')), isEmpty);

    await tester.tap(find.byKey(const Key('ExtraIdDelete')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yes, delete'));
    await tester.pumpAndSettle();

    expect(requests, contains('DELETE /me/extra-ids/5'));
    expect(find.text('Edit Extra ID'), findsNothing);
    expect(find.byKey(const Key('ExtraIdEdit')), findsNothing);
  });

  testWidgets('picture: add it, then remove it only after confirming', (
    tester,
  ) async {
    extraIds = [_extraIdJson(5, 1, 'Selling my car')];
    var picks = 0;
    await pump(
      tester,
      pickPicture: (_) async {
        picks++;
        return _picture;
      },
    );
    await tester.tap(find.byKey(const Key('ExtraIdEdit')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('ExtraIdAddPicture')));
    await tester.pumpAndSettle();
    expect(picks, 1);
    expect(find.byKey(const Key('ExtraIdAddPicture')), findsNothing);
    expect(find.text('Edit picture'), findsOneWidget);

    // Menu → Remove → Cancel keeps the picture.
    await tester.tap(find.byKey(const Key('ExtraIdEditPicture')));
    await tester.pumpAndSettle();
    expect(find.text('Extra ID picture'), findsOneWidget);
    await tester.tap(find.byKey(const Key('ExtraIdRemovePicture')));
    await tester.pumpAndSettle();
    expect(find.text('Remove Extra ID picture?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Edit picture'), findsOneWidget);

    // Menu → Change picks again.
    await tester.tap(find.byKey(const Key('ExtraIdEditPicture')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ExtraIdChangePicture')));
    await tester.pumpAndSettle();
    expect(picks, 2);

    // Menu → Remove → confirm.
    await tester.tap(find.byKey(const Key('ExtraIdEditPicture')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ExtraIdRemovePicture')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ExtraIdRemovePictureConfirm')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ExtraIdAddPicture')), findsOneWidget);
    // Nothing is sent until Save.
    expect(requests.where((r) => r.startsWith('PATCH')), isEmpty);
    await drainPictureRetries(tester);
  });

  testWidgets('a new Extra ID carries the picture it was given', (
    tester,
  ) async {
    await pump(
      tester,
      location: '$extraIdsPath/new',
      pickPicture: (_) async => _picture,
    );
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('ExtraIdLabelField')),
        matching: find.byType(TextField),
      ),
      'Airbnb',
    );
    await tester.tap(find.byKey(const Key('ExtraIdAddPicture')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ExtraIdSubmitButton')));
    await tester.pumpAndSettle();

    expect(bodies.last, {'label': 'Airbnb', 'picture_url': _picture});
    await drainPictureRetries(tester);
  });

  testWidgets('a deep link to an edit screen loads the Extra ID', (
    tester,
  ) async {
    extraIds = [_extraIdJson(7, 3, 'Old bike')];
    await pump(tester, location: '$extraIdsPath/7');

    expect(find.text('Edit Extra ID'), findsOneWidget);
    expect(find.text('Old bike'), findsOneWidget);
  });
}
