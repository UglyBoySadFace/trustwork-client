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
        tester.widget<Text>(find.text('Request more info')).style!.color,
        tokens.white,
      );
      // Verify 2026-09-29 A3: a 1px OUTSIDE stroke of INFO_CALL under 30%
      // white (#758DCC) in both brightnesses, unclipped, with stadium ink.
      final side = (_pill(tester).shape! as StadiumBorder).side;
      expect(side.color, BasicButton.outlinedColorFor(tokens, Brightness.dark));
      expect(side.color, isNot(tokens.infoCall));
      expect(side.width, 1);
      expect(side.strokeAlign, BorderSide.strokeAlignOutside);
      expect(_pill(tester).clipBehavior, Clip.none);
      expect(
        tester.widget<InkWell>(find.byType(InkWell)).customBorder,
        isA<StadiumBorder>(),
      );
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

    testWidgets('BasicButton filled with a tone colour ($brightness)', (
      tester,
    ) async {
      final tokens = brightness == Brightness.dark
          ? TrustworkTokens.dark
          : TrustworkTokens.light;
      await pumpComponent(
        tester,
        Column(
          children: [
            BasicButton(
              label: 'Accept',
              showIcon: false,
              color: tokens.accept,
              onPressed: () {},
            ),
            BasicButton(label: 'Decline', color: tokens.decline),
          ],
        ),
        brightness: brightness,
      );
      final materials = tester
          .widgetList<Material>(
            find.descendant(
              of: find.byType(BasicButton),
              matching: find.byType(Material),
            ),
          )
          .toList();
      // Enabled takes the tone; disabled is the design's Neutral_Dark2.
      expect(materials.map((m) => m.color), [
        tokens.accept,
        tokens.neutralDark2,
      ]);
      // The tone gets its own lighter outside ring; disabled strokes in
      // Neutral_light, as the design's disabled instances do.
      final sides = materials
          .map((m) => (m.shape! as StadiumBorder).side)
          .toList();
      expect(sides.map((s) => s.color), [
        BasicButton.filledStrokeFor(tokens, tokens.accept),
        tokens.neutralLight,
      ]);
      expect(sides[0].color, isNot(tokens.accept));
      expect(
        sides.map((s) => s.strokeAlign),
        everyElement(BorderSide.strokeAlignOutside),
      );
      expect(find.byType(TwIcon), findsOneWidget);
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
      // Verify 2026-09-29 B5: the design's disabled pill (303:4820) is
      // filled Neutral_Dark2 (#636363) with a Neutral_light (#ABABAB)
      // outside stroke and label.
      expect(_pill(tester).color, tokens.neutralDark2);
      expect(tokens.neutralDark2, const Color(0xFF636363));
      final side = (_pill(tester).shape! as StadiumBorder).side;
      expect(side.color, tokens.neutralLight);
      expect(side.strokeAlign, BorderSide.strokeAlignOutside);
      expect(
        tester.widget<Text>(find.text('NEXT')).style!.color,
        tokens.neutralLight,
      );
      expect(tokens.neutralLight, const Color(0xFFABABAB));
      expect(find.byIcon(Icons.check), findsOneWidget);
      expect(
        IconTheme.of(tester.element(find.byIcon(Icons.check))).color,
        tokens.neutralLight,
      );
      expect(tester.widget<InkWell>(find.byType(InkWell)).onTap, isNull);
    });

    testWidgets('BasicButton outlined icon-only, tap ($brightness)', (
      tester,
    ) async {
      var taps = 0;
      await pumpComponent(
        tester,
        BasicButton(
          label: 'Camera',
          variant: BasicButtonVariant.outlinedIcon,
          icon: const TwIcon(TwIcons.camera),
          onPressed: () => taps++,
        ),
        brightness: brightness,
      );
      final tokens = TrustworkTokens.of(
        tester.element(find.byType(BasicButton)),
      );
      final expected = BasicButton.outlinedColorFor(tokens, brightness);
      expect(
        expected,
        brightness == Brightness.dark
            ? isNot(tokens.infoCall)
            : tokens.infoCall,
      );
      // Transparent pill, 1px stroke in the outlined colour.
      final pill = _pill(tester);
      expect(pill.type, MaterialType.transparency);
      expect((pill.shape! as StadiumBorder).side.color, expected);
      expect((pill.shape! as StadiumBorder).side.width, 1);
      expect(
        (pill.shape! as StadiumBorder).side.strokeAlign,
        BorderSide.strokeAlignOutside,
      );
      // The outlined size, the icon in the same colour, no visible label.
      expect(
        tester.getSize(find.byType(BasicButton)),
        const Size(BasicButton.outlinedWidth, BasicButton.outlinedHeight),
      );
      final iconTheme = IconTheme.of(tester.element(find.byType(TwIcon)));
      expect(iconTheme.color, expected);
      expect(iconTheme.size, BasicButton.outlinedIconSize);
      expect(
        tester.getSize(find.byType(TwIcon)),
        const Size.square(BasicButton.outlinedIconSize),
      );
      expect(find.text('Camera'), findsNothing);
      expect(find.byTooltip('Camera'), findsOneWidget);
      expect(find.bySemanticsLabel('Camera'), findsOneWidget);
      await tester.tap(find.byType(BasicButton));
      expect(taps, 1);
    });

    testWidgets('BasicButton outlined disabled ($brightness)', (tester) async {
      await pumpComponent(
        tester,
        const BasicButton(
          label: 'Document',
          variant: BasicButtonVariant.outlinedIcon,
        ),
        brightness: brightness,
      );
      final tokens = TrustworkTokens.of(
        tester.element(find.byType(BasicButton)),
      );
      expect(
        (_pill(tester).shape! as StadiumBorder).side.color,
        tokens.neutralLight,
      );
      // Default icon, tinted grey.
      expect(
        tester.widget<TwIcon>(find.byType(TwIcon)).icon,
        TwIcons.questionCircle,
      );
      expect(
        tester.widget<TwIcon>(find.byType(TwIcon)).color,
        tokens.neutralLight,
      );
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
