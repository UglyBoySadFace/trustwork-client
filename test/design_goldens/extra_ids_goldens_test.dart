// Goldens for the Extra ID screens (Figma `Extra IDs` section, 1650:4191).
// Compare with trustwork/design/figma-business/extra-ids/*.png.

import 'package:flutter/material.dart';

import 'package:api_client/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/pages/extra_ids/extra_id_form_page.dart';
import 'package:fluffychat/pages/extra_ids/extra_ids_page.dart';
import 'package:fluffychat/widgets/matrix.dart';
import '../utils/test_client.dart';
import '../utils/trustwork_test_helpers.dart';
import 'golden_harness.dart';

ExtraId _extraId({String? pictureUrl}) => ExtraId(
  (b) => b
    ..id = 5
    ..number = 1
    ..extraId = '42020000000201'
    ..label = 'Selling my car'
    ..note =
        'This is a note and if it is longer than 1 line, it has a nice three '
        'dots at the end of it'
    ..pictureUrl = pictureUrl
    ..createdAt = DateTime.utc(2026, 12, 7),
);

void main() {
  late Client client;
  const frame = Size(393, 852);

  setUpAll(() async => client = await prepareTestClient(loggedIn: true));

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    mockSecureStorage();
  });

  Future<void> pump(WidgetTester tester, Widget page) => pumpDesignFrame(
    tester,
    Provider<MatrixState>.value(
      value: TestMatrixState(client: client),
      child: page,
    ),
    frame: frame,
  );

  testWidgets('extra-ids-empty', (tester) async {
    await pump(tester, ExtraIdsPage(loadExtraIds: () async => []));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/extra-ids-empty.png'),
    );
  });

  testWidgets('extra-ids-list', (tester) async {
    await pump(tester, ExtraIdsPage(loadExtraIds: () async => [_extraId()]));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/extra-ids-list.png'),
    );
  });

  testWidgets('extra-id-new', (tester) async {
    await pump(tester, const ExtraIdFormPage());
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/extra-id-new.png'),
    );
  });

  testWidgets('extra-id-edit', (tester) async {
    await pump(tester, ExtraIdFormPage(extraId: 5, initial: _extraId()));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/extra-id-edit.png'),
    );
  });

  testWidgets('extra-id-picture-menu', (tester) async {
    await pump(
      tester,
      ExtraIdFormPage(
        extraId: 5,
        initial: _extraId(pictureUrl: 'mxc://s/picture'),
      ),
    );
    await tester.tap(find.byKey(const Key('ExtraIdEditPicture')));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/extra-id-picture-menu.png'),
    );
    await tester.tap(find.byKey(const Key('ExtraIdRemovePicture')));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/extra-id-remove-picture.png'),
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('extra-id-delete', (tester) async {
    await pump(tester, ExtraIdFormPage(extraId: 5, initial: _extraId()));
    await tester.ensureVisible(find.byKey(const Key('ExtraIdDelete')));
    await tester.tap(find.byKey(const Key('ExtraIdDelete')));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/extra-id-delete.png'),
    );
  });
}
