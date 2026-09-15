import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/dialer/widgets/declined_banner.dart';
import 'package:fluffychat/utils/data_sharing/shareable_field.dart';
import '../../widgets/trustwork/trustwork_test_app.dart';

void main() {
  late L10n l10n;
  setUpAll(() async => l10n = await lookupL10n(const Locale('en')));

  test('describeFields groups by category, lowercased', () {
    expect(
      DeclinedBanner.describeFields({
        ShareableField.streetFull,
        ShareableField.country,
      }, l10n),
      'address',
    );
    expect(
      DeclinedBanner.describeFields({
        ShareableField.isAdult,
        ShareableField.state,
      }, l10n),
      'address and age',
    );
    expect(
      DeclinedBanner.describeFields({
        ShareableField.nationalities,
        ShareableField.fullAge,
        ShareableField.street,
      }, l10n),
      'address, age and nationalities',
    );
  });

  for (final brightness in componentBrightnesses) {
    testWidgets('renders the declined copy ($brightness)', (tester) async {
      await pumpComponent(
        tester,
        const DeclinedBanner(fields: [ShareableField.streetFull]),
        brightness: brightness,
      );
      expect(
        find.text(
          "Your address request was declined,\nso the call didn't connect.",
        ),
        findsOneWidget,
      );
    });
  }
}
