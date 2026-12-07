import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/pages/business_accounts/business_widgets.dart';
import 'package:fluffychat/pages/dialer/widgets/caller_header.dart';
import '../../widgets/trustwork/trustwork_test_app.dart';

void main() {
  Future<void> pumpOpener(
    WidgetTester tester,
    Future<void> Function(BuildContext context) onOpen,
  ) => pumpComponent(
    tester,
    Builder(
      builder: (context) => TextButton(
        onPressed: () => onOpen(context),
        child: const Text('open'),
      ),
    ),
  );

  testWidgets('logo sheet: change, remove or cancel', (tester) async {
    final results = <BusinessLogoAction?>[];
    await pumpOpener(
      tester,
      (context) async => results.add(await showBusinessLogoSheet(context)),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Company logo'), findsOneWidget);
    await tester.tap(find.byKey(const Key('BusinessLogoChange')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('BusinessLogoRemove')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(results, [
      BusinessLogoAction.change,
      BusinessLogoAction.remove,
      null,
    ]);
  });

  testWidgets('removing the logo is confirmed first', (tester) async {
    BusinessLogoChange? change;
    await pumpOpener(
      tester,
      (context) async =>
          change = await changeBusinessLogo(context, hasLogo: true),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('BusinessLogoRemove')));
    await tester.pumpAndSettle();
    expect(find.text('Remove company logo?'), findsOneWidget);
    expect(find.text('You can add a new logo at any time.'), findsOneWidget);

    // Cancel on the confirmation: nothing changes.
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(change, isNull);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('BusinessLogoRemove')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('BusinessLogoRemoveConfirm')));
    await tester.pumpAndSettle();
    expect(change?.removed, isTrue);
  });

  test('flag of the Trustwork ID country code', () {
    expect(flagForTrustworkId('420 776 836 170'), '🇨🇿');
    expect(flagForTrustworkId('421 900 000 000'), '🇸🇰');
    expect(flagForTrustworkId('999 000'), isNull);
    expect(flagForTrustworkId(''), isNull);
  });
}
