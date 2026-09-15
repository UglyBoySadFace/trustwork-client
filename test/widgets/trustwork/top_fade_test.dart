import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/widgets/trustwork/top_fade.dart';
import 'trustwork_test_app.dart';

void main() {
  for (final brightness in componentBrightnesses) {
    testWidgets('TopFade ($brightness)', (tester) async {
      await pumpComponent(
        tester,
        const TopFade(height: 97),
        brightness: brightness,
      );
      final tokens = TrustworkTokens.of(tester.element(find.byType(TopFade)));
      expect(
        TopFade.colorFor(tokens),
        (brightness == Brightness.dark
                ? TrustworkTokens.dark
                : TrustworkTokens.light)
            .topFade
            .withValues(alpha: TopFade.opacity),
      );
      final box = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byType(TopFade),
          matching: find.byType(DecoratedBox),
        ),
      );
      expect((box.decoration as BoxDecoration).color, TopFade.colorFor(tokens));
      expect(tester.getSize(find.byType(TopFade)).height, 97);
      expect(
        find.descendant(
          of: find.byType(TopFade),
          matching: find.byType(IgnorePointer),
        ),
        findsOneWidget,
      );
    });
  }
}
