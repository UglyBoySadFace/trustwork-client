import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/widgets/trustwork/tw_badge.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'trustwork_test_app.dart';

void main() {
  for (final brightness in componentBrightnesses) {
    for (final size in [12.0, 26.0]) {
      testWidgets('TwBadge size=$size ($brightness)', (tester) async {
        await pumpComponent(
          tester,
          TwBadge(size: size),
          brightness: brightness,
        );
        final tokens = TrustworkTokens.of(tester.element(find.byType(TwBadge)));
        final icons = tester.widgetList<TwIcon>(find.byType(TwIcon)).toList();
        expect(icons.map((i) => i.icon), [
          TwIcons.shieldFilled,
          TwIcons.shieldCheck,
        ]);
        expect(icons.map((i) => i.color), [tokens.motifBlue, tokens.white]);
        expect(tester.getSize(find.byType(TwBadge)), Size(size, size));
        expect(find.bySemanticsLabel('Trustwork account'), findsOneWidget);
      });
    }
  }
}
