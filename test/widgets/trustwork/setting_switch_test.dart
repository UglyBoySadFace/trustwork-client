import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/widgets/trustwork/setting_switch.dart';
import 'trustwork_test_app.dart';

void main() {
  for (final brightness in componentBrightnesses) {
    for (final value in [true, false]) {
      testWidgets('SettingSwitch value=$value toggles ($brightness)', (
        tester,
      ) async {
        bool? changed;
        await pumpComponent(
          tester,
          SettingSwitch(value: value, onChanged: (v) => changed = v),
          brightness: brightness,
        );
        final sw = tester.widget<Switch>(find.byType(Switch));
        expect(sw.value, value);
        await tester.tap(find.byType(SettingSwitch));
        expect(changed, !value);
      });
    }

    testWidgets('SettingSwitch null onChanged is disabled ($brightness)', (
      tester,
    ) async {
      await pumpComponent(
        tester,
        const SettingSwitch(value: false),
        brightness: brightness,
      );
      expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
    });

    testWidgets('SettingSwitch locked renders on, ignores taps ($brightness)', (
      tester,
    ) async {
      var calls = 0;
      await pumpComponent(
        tester,
        SettingSwitch(value: false, locked: true, onChanged: (_) => calls++),
        brightness: brightness,
      );
      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
      await tester.tap(find.byType(SettingSwitch), warnIfMissed: false);
      expect(calls, 0);
    });
  }
}
