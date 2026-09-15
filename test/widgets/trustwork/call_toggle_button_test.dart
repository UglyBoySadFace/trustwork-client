import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/widgets/trustwork/call_toggle_button.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'trustwork_test_app.dart';

void main() {
  for (final brightness in componentBrightnesses) {
    for (final icon in [TwIcons.microphoneOff, TwIcons.speaker]) {
      for (final state in CallToggleState.values) {
        testWidgets('CallToggleButton ${icon.assetPath} $state ($brightness)', (
          tester,
        ) async {
          var taps = 0;
          await pumpComponent(
            tester,
            CallToggleButton(icon: icon, state: state, onPressed: () => taps++),
            brightness: brightness,
          );
          final tokens = TrustworkTokens.of(
            tester.element(find.byType(CallToggleButton)),
          );
          final tw = tester.widget<TwIcon>(find.byType(TwIcon));
          expect(tw.icon, icon);
          expect(tw.color, CallToggleButton.colorFor(tokens, state));
          await tester.tap(find.byType(CallToggleButton));
          expect(taps, state == CallToggleState.unavailable ? 0 : 1);
        });
      }
    }

    testWidgets('CallToggleButton null onPressed is disabled ($brightness)', (
      tester,
    ) async {
      await pumpComponent(
        tester,
        const CallToggleButton(
          icon: TwIcons.speaker,
          state: CallToggleState.active,
        ),
        brightness: brightness,
      );
      expect(
        tester.widget<IconButton>(find.byType(IconButton)).onPressed,
        isNull,
      );
    });
  }
}
