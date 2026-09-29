import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/widgets/trustwork/arrows.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'trustwork_test_app.dart';

void main() {
  List<BoxDecoration> dots(WidgetTester tester) => tester
      .widgetList<DecoratedBox>(
        find.descendant(
          of: find.byType(Arrows),
          matching: find.byType(DecoratedBox),
        ),
      )
      .map((box) => box.decoration as BoxDecoration)
      .toList();

  for (final brightness in componentBrightnesses) {
    for (var current = 0; current < 3; current++) {
      testWidgets('Arrows Property 1=${current + 1} ($brightness)', (
        tester,
      ) async {
        await pumpComponent(
          tester,
          Arrows(current: current),
          brightness: brightness,
        );
        expect(tester.getSize(find.byType(Arrows)), const Size(46, 12));

        final tokens = TrustworkTokens.of(tester.element(find.byType(Arrows)));
        final color = Arrows.defaultColor(tokens, brightness);
        expect(
          color,
          brightness == Brightness.dark
              ? Color.alphaBlend(
                  TrustworkPalette.white.withValues(alpha: 0.3),
                  TrustworkPalette.infoCall,
                )
              : TrustworkPalette.infoCall,
        );

        final arrow = tester.widget<TwIcon>(find.byType(TwIcon));
        expect(arrow.icon, TwIcons.brushArrow);
        expect(arrow.size, Arrows.arrowSize);
        expect(arrow.color, color);
        expect(
          tester.getTopLeft(find.byType(TwIcon)).dx -
              tester.getTopLeft(find.byType(Arrows)).dx,
          current * (Arrows.dotSize + Arrows.gap),
        );

        final decorations = dots(tester);
        expect(decorations, hasLength(2));
        expect(
          decorations.where((d) => d.color == color),
          hasLength(current),
          reason: 'past pages are filled',
        );
        expect(
          decorations.where((d) => d.color == null),
          hasLength(2 - current),
          reason: 'future pages are rings',
        );
        for (final d in decorations) {
          expect(d.shape, BoxShape.circle);
          expect(d.border!.top.color, color);
          expect(d.border!.top.width, Arrows.dotStroke);
        }
      });
    }
  }

  testWidgets('Arrows honours an explicit colour', (tester) async {
    const color = Color(0xFF123456);
    await pumpComponent(tester, const Arrows(current: 1, color: color));
    expect(tester.widget<TwIcon>(find.byType(TwIcon)).color, color);
    expect(dots(tester).every((d) => d.border!.top.color == color), isTrue);
  });
}
