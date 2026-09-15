import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/widgets/trustwork/search_field_nav_top.dart';
import 'trustwork_test_app.dart';

void main() {
  const clear = Key('SearchFieldNavTopClear');
  const cancel = Key('SearchFieldNavTopCancel');

  for (final brightness in componentBrightnesses) {
    for (final active in [false, true]) {
      testWidgets('SearchFieldNavTop active=$active ($brightness)', (
        tester,
      ) async {
        final controller = TextEditingController();
        addTearDown(controller.dispose);
        var cancels = 0;
        final changes = <String>[];
        await pumpComponent(
          tester,
          SizedBox(
            width: 393,
            child: SearchFieldNavTop(
              controller: controller,
              active: active,
              onCancel: () => cancels++,
              onChanged: changes.add,
              trailing: const SizedBox(key: Key('trailing')),
            ),
          ),
          brightness: brightness,
        );
        final tokens = TrustworkTokens.of(
          tester.element(find.byType(SearchFieldNavTop)),
        );
        final pill = tester.widget<Container>(
          find
              .descendant(
                of: find.byType(SearchFieldNavTop),
                matching: find.byType(Container),
              )
              .first,
        );
        expect(
          (pill.decoration! as BoxDecoration).color,
          SearchFieldNavTop.pillColorFor(tokens, active: active),
        );
        expect(find.byKey(const Key('trailing')), findsOneWidget);

        // Clear is hidden while empty.
        expect(find.byKey(clear), findsNothing);
        await tester.enterText(find.byType(TextField), 'abc');
        await tester.pump();
        expect(changes, ['abc']);
        expect(find.byKey(clear), findsOneWidget);

        await tester.tap(find.byKey(clear));
        await tester.pump();
        expect(controller.text, isEmpty);
        expect(find.byKey(clear), findsNothing);
        expect(cancels, 0);

        await tester.tap(find.byKey(cancel));
        expect(cancels, 1);
      });
    }
  }
}
