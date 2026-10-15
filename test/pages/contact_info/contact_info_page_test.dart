import 'package:flutter/material.dart';

import 'package:api_client/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/l10n/l10n_en.dart';
import 'package:fluffychat/pages/contact_info/contact_info_page.dart';
import 'package:fluffychat/pages/contact_info/view_model/contact_info_view_model.dart';
import 'package:fluffychat/widgets/trustwork/action_type_shortinfo_combo.dart';
import '../../design_goldens/contact_info_goldens.dart';
import '../../utils/test_client.dart';

void main() {
  late Client client;

  setUpAll(() async {
    client = await prepareTestClient(loggedIn: true);
  });

  group('formatting', () {
    test('View All count is capped at 99+', () {
      expect(ContactInfoPage.cappedCount(7), '7');
      expect(ContactInfoPage.cappedCount(99), '99');
      expect(ContactInfoPage.cappedCount(100), '99+');
    });

    test('address: full, else street + region, else country', () {
      expect(
        ContactInfoPage.addressOf(
          SharedData((b) => b..streetFull = 'Blechová 18, Prague 5'),
        ),
        'Blechová 18, Prague 5',
      );
      expect(
        ContactInfoPage.addressOf(
          SharedData(
            (b) => b
              ..street = 'Blechová'
              ..state = 'Prague',
          ),
        ),
        'Blechová, Prague',
      );
      expect(
        ContactInfoPage.addressOf(SharedData((b) => b..country = 'CZ')),
        'CZ',
      );
      expect(ContactInfoPage.addressOf(SharedData()), isNull);
    });

    test('age: exact, else decade, else adult', () {
      final l10n = L10nEn();
      expect(
        ContactInfoPage.ageOf(
          SharedData(
            (b) => b
              ..fullAge = 47
              ..decadeOfAge = '40s',
          ),
          l10n,
        ),
        '47',
      );
      expect(
        ContactInfoPage.ageOf(SharedData((b) => b..decadeOfAge = '40s'), l10n),
        '40s',
      );
      expect(
        ContactInfoPage.ageOf(SharedData((b) => b..isAdult = true), l10n),
        l10n.shareableFieldIsAdultYes,
      );
      expect(ContactInfoPage.ageOf(SharedData(), l10n), isNull);
    });
  });

  testWidgets('recents collapse to 5 with View All, expand to all', (
    tester,
  ) async {
    seedContactRooms(client);
    await pumpContactInfo(tester, client, mode: ContactInfoMode.contact);

    expect(find.text('Contact information'), findsOneWidget);
    expect(find.byType(ActionTypeShortinfoCombo), findsNWidgets(5));
    expect(find.text('View All (7)'), findsOneWidget);

    await tester.tap(find.byKey(const Key('ContactInfoRecentsToggle')));
    await tester.pump();
    await tester.scrollUntilVisible(
      find.text('Show less'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byType(ActionTypeShortinfoCombo), findsNWidgets(7));
    expect(find.text('Show less'), findsOneWidget);
    await tearDownContactInfo(tester);
  });

  testWidgets('less hides ADDRESS / AGE, more shows them again', (
    tester,
  ) async {
    seedContactRooms(client);
    await pumpContactInfo(tester, client, mode: ContactInfoMode.contact);

    expect(find.text('Blechová 18, Prague 5'), findsOneWidget);
    expect(find.text('47'), findsOneWidget);
    await tester.tap(find.text('less'));
    await tester.pump();
    expect(find.byKey(const Key('ContactInfoAddress')), findsNothing);
    expect(find.byKey(const Key('ContactInfoAge')), findsNothing);
    await tester.tap(find.text('more'));
    await tester.pump();
    expect(find.byKey(const Key('ContactInfoAddress')), findsOneWidget);
    await tearDownContactInfo(tester);
  });

  testWidgets('nothing shared: no chip and no ADDRESS / AGE rows', (
    tester,
  ) async {
    seedContactRooms(client);
    await pumpContactInfo(
      tester,
      client,
      mode: ContactInfoMode.contact,
      state: const ContactInfoState(),
    );
    expect(find.byKey(const Key('ContactInfoMoreLess')), findsNothing);
    expect(find.byKey(const Key('ContactInfoAddress')), findsNothing);
    expect(find.text('No recent activity yet'), findsOneWidget);
    await tearDownContactInfo(tester);
  });

  testWidgets('See what you share opens sharing for this contact', (
    tester,
  ) async {
    seedContactRooms(client);
    await pumpContactInfo(tester, client, mode: ContactInfoMode.contact);
    expect(
      find.text('See what you share with $contactInfoName'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('ContactInfoSeeWhatYouShare')));
    await tester.pumpAndSettle();
    expect(find.text('Sharing $contactInfoPartner'), findsOneWidget);
    await tearDownContactInfo(tester);
  });

  testWidgets('menu offers Remove contact', (tester) async {
    seedContactRooms(client);
    await pumpContactInfo(tester, client, mode: ContactInfoMode.contact);
    await tester.tap(find.byKey(const Key('ContactInfoMenu')));
    await tester.pumpAndSettle();
    expect(find.text('Remove contact'), findsOneWidget);
    await tearDownContactInfo(tester);
  });

  testWidgets('last call: info collapsed, the call with its duration', (
    tester,
  ) async {
    seedContactRooms(client);
    await pumpContactInfo(tester, client, mode: ContactInfoMode.lastCall);

    expect(find.text('Last call information'), findsOneWidget);
    expect(find.text('more'), findsOneWidget);
    expect(find.byKey(const Key('ContactInfoAddress')), findsNothing);
    expect(find.text('RECENTS'), findsNothing);
    expect(find.byKey(const Key('ContactInfoSeeWhatYouShare')), findsNothing);
    expect(find.text('10/8/2026'), findsOneWidget);
    expect(find.text('Incoming call'), findsOneWidget);
    expect(find.text('15 min, 12 sec'), findsOneWidget);
    await tearDownContactInfo(tester);
  });
}
