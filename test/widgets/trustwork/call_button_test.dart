import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/widgets/trustwork/call_button.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'trustwork_test_app.dart';

void main() {
  for (final brightness in componentBrightnesses) {
    for (final kind in CallButtonKind.values) {
      testWidgets('CallButton $kind enabled + tap ($brightness)', (
        tester,
      ) async {
        var taps = 0;
        await pumpComponent(
          tester,
          CallButton(kind: kind, caption: 'Cap', onPressed: () => taps++),
          brightness: brightness,
        );
        final tokens = TrustworkTokens.of(
          tester.element(find.byType(CallButton)),
        );
        final material = tester.widget<Material>(
          find.descendant(
            of: find.byType(CallButton),
            matching: find.byType(Material),
          ),
        );
        expect(material.color, switch (kind) {
          CallButtonKind.start => tokens.motifWhite,
          CallButtonKind.accept => tokens.accept,
          CallButtonKind.refuse => tokens.decline,
        });
        expect(
          tester.widget<TwIcon>(find.byType(TwIcon)).icon,
          kind == CallButtonKind.refuse ? TwIcons.handsetDecline : TwIcons.call,
        );
        expect(find.text('Cap'), findsOneWidget);
        await tester.tap(find.byType(InkWell));
        expect(taps, 1);
      });

      testWidgets('CallButton $kind disabled ($brightness)', (tester) async {
        await pumpComponent(
          tester,
          CallButton(kind: kind),
          brightness: brightness,
        );
        final tokens = TrustworkTokens.of(
          tester.element(find.byType(CallButton)),
        );
        final material = tester.widget<Material>(
          find.descendant(
            of: find.byType(CallButton),
            matching: find.byType(Material),
          ),
        );
        expect(material.color, tokens.neutralLight);
        expect(tester.widget<InkWell>(find.byType(InkWell)).onTap, isNull);
      });
    }
  }
}
