import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/widgets/trustwork/sharing_info.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'trustwork_test_app.dart';

void main() {
  for (final brightness in componentBrightnesses) {
    for (final icon in [TwIcons.address, TwIcons.age]) {
      testWidgets('SharingInfo ${icon.assetPath} ($brightness)', (
        tester,
      ) async {
        await pumpComponent(
          tester,
          const SharingInfo(
            icon: TwIcons.address,
            label: 'COUNTRY (mandatory)',
            value: 'Czech Republic',
          ),
          brightness: brightness,
        );
        expect(tester.takeException(), isNull);
        final tokens = TrustworkTokens.of(
          tester.element(find.byType(SharingInfo)),
        );
        expect(find.byType(TwIcon), findsOneWidget);
        expect(
          tester.widget<Text>(find.text('COUNTRY (mandatory)')).style!.color,
          SharingInfo.labelColorFor(tokens),
        );
        expect(
          tester.widget<Text>(find.text('Czech Republic')).style!.color,
          SharingInfo.valueColorFor(tokens),
        );
      });
    }
  }
}
