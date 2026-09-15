import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/widgets/trustwork/call_button.dart';
import 'package:fluffychat/widgets/trustwork/decline_answer.dart';
import 'trustwork_test_app.dart';

void main() {
  for (final brightness in componentBrightnesses) {
    testWidgets('DeclineAnswer callbacks + middle slot ($brightness)', (
      tester,
    ) async {
      var declined = 0;
      var answered = 0;
      await pumpComponent(
        tester,
        SizedBox(
          width: 283,
          child: DeclineAnswer(
            onDecline: () => declined++,
            onAnswer: () => answered++,
            middle: const [Text('middle')],
          ),
        ),
        brightness: brightness,
      );
      expect(find.text('Decline'), findsOneWidget);
      expect(find.text('Accept'), findsOneWidget);
      expect(find.text('middle'), findsOneWidget);
      final buttons = tester
          .widgetList<CallButton>(find.byType(CallButton))
          .toList();
      expect(buttons.map((b) => b.kind), [
        CallButtonKind.refuse,
        CallButtonKind.accept,
      ]);
      await tester.tap(find.text('Decline'));
      await tester.tap(find.byType(InkWell).first);
      await tester.tap(find.byType(InkWell).last);
      expect(declined, 1);
      expect(answered, 1);
    });

    testWidgets('DeclineAnswer null callbacks disable ($brightness)', (
      tester,
    ) async {
      await pumpComponent(
        tester,
        const DeclineAnswer(onDecline: null, onAnswer: null),
        brightness: brightness,
      );
      for (final ink in tester.widgetList<InkWell>(find.byType(InkWell))) {
        expect(ink.onTap, isNull);
      }
    });
  }
}
