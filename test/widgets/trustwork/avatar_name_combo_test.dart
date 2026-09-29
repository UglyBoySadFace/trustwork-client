import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/trustwork/avatar_name_combo.dart';
import 'trustwork_test_app.dart';

enum _Status { none, verified, unknown }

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

    for (final status in _Status.values) {
      for (final suffix in [null, '(ověřený)']) {
        testWidgets(
          'AvatarNameCombo compact status=${status.name} suffix=$suffix '
          '($brightness)',
          (tester) async {
            final unknown = status == _Status.unknown;
            await pumpComponent(
              tester,
              SizedBox(
                width: 320,
                child: AvatarNameCombo(
                  layout: AvatarNameComboLayout.compact,
                  avatar: Avatar(
                    name: 'Silný Orel',
                    size: AvatarNameCombo.compactAvatarSize,
                    identity: unknown
                        ? AvatarIdentity.unknown
                        : AvatarIdentity.known,
                    unknownStyle: AvatarUnknownStyle.ringed,
                  ),
                  name: 'Silný Orel',
                  unknown: unknown,
                  verified: status == _Status.verified,
                  unknownSuffix: suffix,
                  verifiedSuffix: suffix,
                ),
              ),
              brightness: brightness,
            );
            final tokens = TrustworkTokens.of(
              tester.element(find.byType(AvatarNameCombo)),
            );

            // The name is alone on its line, in `nameList`.
            final name = tester.widget<Text>(find.text('Silný Orel'));
            expect(name.style!.fontSize, tokens.nameList.fontSize);
            expect(name.style!.fontWeight, tokens.nameList.fontWeight);
            expect(
              name.style!.color,
              AvatarNameCombo.nameColorFor(tokens, unknown: unknown),
            );
            expect(
              tester.getSize(find.byType(Avatar)),
              const Size.square(AvatarNameCombo.compactAvatarSize),
            );

            final expected = switch (status) {
              _Status.none => null,
              _Status.verified => suffix ?? '(Verified)',
              _Status.unknown => suffix ?? '(unknown)',
            };
            if (expected == null) {
              expect(find.byType(Text), findsNWidgets(2)); // name + initials
              return;
            }
            final line = find.text(expected);
            expect(line, findsOneWidget);
            final style = tester.widget<Text>(line).style!;
            expect(style.fontSize, AvatarNameCombo.compactStatusFontSize);
            expect(
              style.fontWeight,
              unknown ? FontWeight.w600 : FontWeight.w500,
            );
            expect(
              style.color,
              unknown
                  ? tokens.orange
                  : tokens.onSurfaceStrong.withValues(
                      alpha: AvatarNameCombo.compactStatusAlpha,
                    ),
            );
            // Second line, below the name.
            expect(
              tester.getTopLeft(line).dy,
              greaterThanOrEqualTo(
                tester.getBottomLeft(find.text('Silný Orel')).dy +
                    AvatarNameCombo.compactLineGap,
              ),
            );
          },
        );
      }
    }

    testWidgets('AvatarNameCombo compact subtitle replaces the status line '
        '($brightness)', (tester) async {
      await pumpComponent(
        tester,
        const SizedBox(
          width: 320,
          child: AvatarNameCombo(
            layout: AvatarNameComboLayout.compact,
            avatar: SizedBox.square(
              dimension: AvatarNameCombo.compactAvatarSize,
            ),
            name: 'John Doe',
            verified: true,
            subtitle: Text('Connecting…'),
          ),
        ),
        brightness: brightness,
      );
      final tokens = TrustworkTokens.of(
        tester.element(find.byType(AvatarNameCombo)),
      );
      expect(find.text('(Verified)'), findsNothing);
      final subtitle = find.text('Connecting…');
      expect(subtitle, findsOneWidget);
      // Inherits the neutral 8px status style.
      final style = DefaultTextStyle.of(tester.element(subtitle)).style;
      expect(style.fontSize, AvatarNameCombo.compactStatusFontSize);
      expect(
        style.color,
        AvatarNameCombo.compactStatusStyleFor(tokens, unknown: false).color,
      );
    });
  }
}
