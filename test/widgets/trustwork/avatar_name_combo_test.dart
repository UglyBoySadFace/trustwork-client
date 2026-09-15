import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/trustwork/avatar_name_combo.dart';
import 'trustwork_test_app.dart';

void main() {
  for (final brightness in componentBrightnesses) {
    for (final unknown in [false, true]) {
      for (final suffix in [null, '(neznámý)']) {
        testWidgets(
          'AvatarNameCombo unknown=$unknown suffix=$suffix ($brightness)',
          (tester) async {
            await pumpComponent(
              tester,
              SizedBox(
                width: 320,
                child: AvatarNameCombo(
                  avatar: Avatar(
                    name: 'John Doe',
                    size: 29,
                    identity: unknown
                        ? AvatarIdentity.unknown
                        : AvatarIdentity.known,
                  ),
                  name: 'John Doe',
                  unknown: unknown,
                  unknownSuffix: suffix,
                  subtitle: const Text('status'),
                ),
              ),
              brightness: brightness,
            );
            final tokens = TrustworkTokens.of(
              tester.element(find.byType(AvatarNameCombo)),
            );
            final expected = unknown
                ? 'John Doe ${suffix ?? '(UNKNOWN)'}'
                : 'John Doe';
            final finder = find.text(expected, findRichText: true);
            expect(finder, findsOneWidget);
            final text = tester.widget<RichText>(finder);
            expect(
              text.text.style!.color,
              AvatarNameCombo.nameColorFor(tokens, unknown: unknown),
            );
            expect(text.text.style!.fontWeight, tokens.heads.fontWeight);
            expect(find.text('status'), findsOneWidget);
          },
        );
      }
    }
  }
}
