import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/widgets/trustwork/trustwork_logo_and_name.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'trustwork_test_app.dart';

void main() {
  for (final brightness in componentBrightnesses) {
    for (final tone in TrustworkLogoTone.values) {
      testWidgets('TrustworkLogoAndName $tone ($brightness)', (tester) async {
        await pumpComponent(
          tester,
          TrustworkLogoAndName(tone: tone),
          brightness: brightness,
        );
        final tokens = TrustworkTokens.of(
          tester.element(find.byType(TrustworkLogoAndName)),
        );
        final expected = TrustworkLogoAndName.colorFor(tokens, tone);
        final text = tester.widget<Text>(find.text('TRUSTWORK'));
        expect(text.style?.color, expected);
        expect(text.style?.fontFamily, TrustworkTokens.uiFontFamily);
        expect(tester.widget<TwIcon>(find.byType(TwIcon)).color, expected);
      });
    }
  }

  testWidgets('showName false renders only the shield', (tester) async {
    await pumpComponent(tester, const TrustworkLogoAndName(showName: false));
    expect(find.text('TRUSTWORK'), findsNothing);
    expect(find.byType(TwIcon), findsOneWidget);
  });
}
