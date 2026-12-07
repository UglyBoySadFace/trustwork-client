import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/pages/my_info/my_info_page.dart';
import 'package:fluffychat/pages/my_info/view_model/my_info_view_model.dart';
import 'package:fluffychat/utils/call_history/call_history_service.dart';
import 'package:fluffychat/utils/contacts/contacts_cache.dart';
import 'package:fluffychat/widgets/matrix.dart';
import '../../design_goldens/golden_harness.dart';
import '../../utils/test_client.dart';
import '../../utils/trustwork_test_helpers.dart';

void main() {
  late Client client;

  setUpAll(() async {
    client = await prepareTestClient(loggedIn: true);
  });

  Future<void> pump(WidgetTester tester, MyInfoState state) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      ContactsCache.storageKey: jsonEncode(<String, String>{}),
    });
    final prefs = await tester.runAsync(SharedPreferences.getInstance);
    final matrixState = TestMatrixState(client: client, store: prefs)
      ..contactsCache.loadFromStore(prefs!);
    await pumpDesignFrame(
      tester,
      Provider<MatrixState>.value(
        value: matrixState,
        child: MyInfoPage(
          createViewModel: () => MyInfoViewModel.fixed(
            state,
            client: client,
            callHistory: CallHistoryService(client),
          ),
        ),
      ),
      frame: const Size(393, 1088),
    );
  }

  testWidgets('sharing settings instead of recents, no settings entry', (
    tester,
  ) async {
    await pump(
      tester,
      const MyInfoState(mxid: '@u1:s', displayName: 'Me', loading: false),
    );
    expect(find.byKey(const Key('MyInfoSharingGeneral')), findsOneWidget);
    expect(find.byKey(const Key('MyInfoSharingIndividual')), findsOneWidget);
    expect(find.byKey(const Key('MyInfoRecentsEmpty')), findsNothing);
    expect(find.byKey(const Key('MyInfoSettingsTile')), findsNothing);
    expect(find.text('Me'), findsWidgets);
  });

  testWidgets('About me lists who I am; no duplicate "see what you share"', (
    tester,
  ) async {
    await pump(
      tester,
      const MyInfoState(
        mxid: '@u420776836170:s',
        displayName: 'Leoš Václavík',
        statusMessage: 'I love using Trustwork',
        phone: '+420 776 836 170',
        loading: false,
      ),
    );
    expect(find.byKey(const Key('MyInfoSeeWhatYouShare')), findsNothing);

    await tester.scrollUntilVisible(
      find.byKey(const Key('MyInfoAboutPhone')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    String valueOf(String key) => tester
        .widget<Text>(
          find.descendant(
            of: find.byKey(Key(key)),
            matching: find.byKey(const Key('MyInfoAboutValue')),
          ),
        )
        .data!;
    expect(valueOf('MyInfoAboutName'), 'Leoš Václavík');
    expect(valueOf('MyInfoAboutNumber'), '420 776 836 170');
    // Figma `Extra ID 00`: the Extra IDs entry sits under the number.
    expect(valueOf('MyInfoExtraIds'), 'Create IDs for any purpose');
    expect(
      tester.getTopLeft(find.byKey(const Key('MyInfoExtraIds'))).dy,
      greaterThan(
        tester.getTopLeft(find.byKey(const Key('MyInfoAboutNumber'))).dy,
      ),
    );
    expect(valueOf('MyInfoAboutCountry'), 'Czech Republic');
    expect(valueOf('MyInfoAboutStatus'), 'I love using Trustwork');
    expect(valueOf('MyInfoAboutPhone'), '+420 776 836 170');
    expect(find.byKey(const Key('MyInfoAboutAddress')), findsOneWidget);
  });
}
