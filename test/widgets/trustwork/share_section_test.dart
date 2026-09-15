import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/data_sharing/shareable_field.dart';
import 'package:fluffychat/widgets/trustwork/share_section.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'trustwork_test_app.dart';

void main() {
  for (final brightness in componentBrightnesses) {
    for (final tone in ShareSectionTone.values) {
      for (final category in ShareableCategory.values) {
        testWidgets('ShareSection $category $tone ($brightness)', (
          tester,
        ) async {
          final changes = <(ShareableField, bool)>[];
          await pumpComponent(
            tester,
            SizedBox(
              width: 320,
              child: Builder(
                builder: (context) => ShareSection(
                  category: category,
                  tone: tone,
                  footer: const Text('footer'),
                  entries: ShareSection.entriesFor(
                    category,
                    L10n.of(context),
                    isOn: (f) => f.level.isEven,
                    onChanged: (f, v) => changes.add((f, v)),
                  ),
                ),
              ),
            ),
            brightness: brightness,
          );
          expect(tester.takeException(), isNull);
          final tokens = TrustworkTokens.of(
            tester.element(find.byType(ShareSection)),
          );
          expect(find.byType(TwIcon), findsOneWidget);
          expect(
            find.byType(ShareSectionLine),
            findsNWidgets(category.fields.length),
          );
          expect(find.text('footer'), findsOneWidget);
          final card = tester
              .widgetList<DecoratedBox>(
                find.descendant(
                  of: find.byType(ShareSection),
                  matching: find.byType(DecoratedBox),
                ),
              )
              .map((b) => b.decoration)
              .whereType<BoxDecoration>()
              .firstWhere((d) => d.borderRadius != null);
          expect(card.color, ShareSection.fillFor(tokens, tone));

          final switches = find.byType(Switch);
          // Tap the last (non-mandatory) switch.
          await tester.tap(switches.last);
          await tester.pump();
          expect(changes, hasLength(1));
          expect(changes.single.$1, category.fields.last);
        });
      }
    }

    testWidgets('country row is locked and ignores taps ($brightness)', (
      tester,
    ) async {
      final changes = <ShareableField>[];
      await pumpComponent(
        tester,
        SizedBox(
          width: 320,
          child: Builder(
            builder: (context) => ShareSection(
              category: ShareableCategory.address,
              entries: ShareSection.entriesFor(
                ShareableCategory.address,
                L10n.of(context),
                isOn: (_) => false,
                onChanged: (f, _) => changes.add(f),
              ),
            ),
          ),
        ),
        brightness: brightness,
      );
      expect(find.textContaining('(mandatory)'), findsOneWidget);
      expect(find.textContaining('Czech Republic'), findsOneWidget);
      final first = find.byType(Switch).first;
      expect(tester.widget<Switch>(first).value, isTrue);
      await tester.tap(first, warnIfMissed: false);
      await tester.pump();
      expect(changes, isEmpty);
    });

    testWidgets('busy disables the switch ($brightness)', (tester) async {
      var calls = 0;
      await pumpComponent(
        tester,
        SizedBox(
          width: 320,
          child: ShareSectionLine(
            row: InfoshareOn(
              label: 'Street',
              on: true,
              busy: true,
              onChanged: (_) => calls++,
            ),
          ),
        ),
        brightness: brightness,
      );
      expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
      await tester.tap(find.byType(Switch));
      await tester.pump();
      expect(calls, 0);
      expect(find.text('STREET'), findsOneWidget);
    });

    testWidgets('InfoshareOn value line ($brightness)', (tester) async {
      await pumpComponent(
        tester,
        const SizedBox(
          width: 320,
          child: InfoshareOn(label: 'Street', value: 'Plechová', on: false),
        ),
        brightness: brightness,
      );
      final tokens = TrustworkTokens.of(
        tester.element(find.byType(InfoshareOn)),
      );
      expect(
        tester.widget<Text>(find.text('Plechová')).style!.color,
        InfoshareOn.valueColorFor(tokens),
      );
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    });
  }
}
