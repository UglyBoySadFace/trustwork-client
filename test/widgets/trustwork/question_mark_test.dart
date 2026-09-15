import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/widgets/trustwork/question_mark.dart';
import 'trustwork_test_app.dart';

void main() {
  for (final brightness in componentBrightnesses) {
    for (final variant in QuestionMarkVariant.values) {
      testWidgets('QuestionMark $variant ($brightness)', (tester) async {
        await pumpComponent(
          tester,
          QuestionMark(variant: variant, size: 40),
          brightness: brightness,
        );
        final tokens = TrustworkTokens.of(
          tester.element(find.byType(QuestionMark)),
        );
        final glyph = tester.widget<Text>(find.text('?'));
        expect(glyph.style!.color, QuestionMark.glyphColorFor(tokens, variant));
        expect(glyph.style!.fontSize, 40 * QuestionMark.glyphRatio);
        final disc = tester.widget<Container>(
          find.descendant(
            of: find.byType(QuestionMark),
            matching: find.byType(Container),
          ),
        );
        expect(disc.decoration, QuestionMark.decorationFor(tokens, variant));
        expect(tester.getSize(find.byType(QuestionMark)), const Size(40, 40));
      });
    }
  }
}
