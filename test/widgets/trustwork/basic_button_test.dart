import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/widgets/trustwork/basic_button.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'trustwork_test_app.dart';

Material _pill(WidgetTester tester) => tester.widget<Material>(
  find.descendant(
    of: find.byType(BasicButton),
    matching: find.byType(Material),
  ),
);

void main() {
  for (final brightness in componentBrightnesses) {
    testWidgets('BasicButton enabled, default icon, tap ($brightness)', (
      tester,
    ) async {
      var taps = 0;
      await pumpComponent(
        tester,
        BasicButton(label: 'Request more info', onPressed: () => taps++),
        brightness: brightness,
      );
      final tokens = TrustworkTokens.of(
        tester.element(find.byType(BasicButton)),
      );
      expect(_pill(tester).color, tokens.infoCall);
      expect(
        tester.widget<TwIcon>(find.byType(TwIcon)).icon,
        TwIcons.questionCircle,
      );
      expect(
        tester.getSize(find.byType(BasicButton)).height,
        greaterThanOrEqualTo(BasicButton.height),
      );
      await tester.tap(find.text('Request more info'));
      expect(taps, 1);
    });

    testWidgets('BasicButton disabled, custom icon ($brightness)', (
      tester,
    ) async {
      await pumpComponent(
        tester,
        const BasicButton(label: 'NEXT', icon: Icon(Icons.check)),
        brightness: brightness,
      );
      final tokens = TrustworkTokens.of(
        tester.element(find.byType(BasicButton)),
      );
      expect(_pill(tester).color, tokens.neutralLight);
      expect(find.byIcon(Icons.check), findsOneWidget);
      expect(tester.widget<InkWell>(find.byType(InkWell)).onTap, isNull);
    });

    testWidgets('BasicButton without icon ($brightness)', (tester) async {
      await pumpComponent(
        tester,
        BasicButton(label: 'VERIFY', showIcon: false, onPressed: () {}),
        brightness: brightness,
      );
      expect(find.byType(TwIcon), findsNothing);
      expect(find.text('VERIFY'), findsOneWidget);
    });
  }
}
