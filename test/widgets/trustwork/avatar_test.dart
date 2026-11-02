import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/mxc_image.dart';
import 'package:fluffychat/widgets/trustwork/question_mark.dart';
import 'package:fluffychat/widgets/trustwork/tw_badge.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import '../../utils/test_client.dart';
import 'trustwork_test_app.dart';

enum _Content { image, initials, placeholder }

void main() {
  late Client client;

  setUpAll(() async {
    client = await prepareTestClient();
  });

  test('initialsOf takes the first letters of the first two words', () {
    expect(Avatar.initialsOf('Moudrý wlk Sova'), 'MW');
    expect(Avatar.initialsOf('  jan  '), 'J');
    expect(Avatar.initialsOf('Šťastný liška'), 'ŠL');
    expect(Avatar.initialsOf(''), '');
    expect(Avatar.initialsOf(null), '');
  });

  test('AvatarSize presets: list enlarged to WhatsApp size, big as Figma', () {
    expect(AvatarSize.list.dimension, 52);
    expect(AvatarSize.big.dimension, 96);
  });

  for (final brightness in componentBrightnesses) {
    for (final preset in AvatarSize.values) {
      for (final identity in AvatarIdentity.values) {
        for (final badge in [false, true]) {
          for (final content in _Content.values) {
            testWidgets(
              'Avatar $preset $identity badge=$badge $content ($brightness)',
              (tester) async {
                final size = preset.dimension;
                await pumpComponent(
                  tester,
                  Avatar(
                    client: client,
                    size: size,
                    identity: identity,
                    trustworkBadge: badge,
                    name: content == _Content.placeholder ? null : 'Moudrý Wlk',
                    mxContent: content == _Content.image
                        ? Uri.parse('mxc://example.invalid/pic')
                        : null,
                  ),
                  brightness: brightness,
                );
                expect(tester.takeException(), isNull);
                expect(tester.getSize(find.byType(Avatar)), Size(size, size));

                final unknown = identity == AvatarIdentity.unknown;
                expect(find.byType(TwBadge), findsNWidgets(badge ? 1 : 0));

                switch (content) {
                  case _Content.image:
                    expect(find.byType(MxcImage), findsOneWidget);
                    final marks = tester.widgetList<QuestionMark>(
                      find.byType(QuestionMark),
                    );
                    expect(marks, hasLength(unknown ? 1 : 0));
                    if (unknown) {
                      expect(
                        marks.single.size,
                        size * Avatar.questionBadgeRatio,
                      );
                    }
                  case _Content.initials:
                  case _Content.placeholder:
                    expect(find.byType(MxcImage), findsNothing);
                    if (unknown) {
                      final mark = tester.widget<QuestionMark>(
                        find.byType(QuestionMark),
                      );
                      expect(mark.size, size);
                      expect(find.text('MW'), findsNothing);
                    } else {
                      expect(find.byType(QuestionMark), findsNothing);
                      expect(
                        find.text('MW'),
                        content == _Content.initials
                            ? findsOneWidget
                            : findsNothing,
                      );
                      expect(
                        find.byWidgetPredicate(
                          (w) => w is TwIcon && w.icon == TwIcons.astronaut,
                        ),
                        content == _Content.placeholder
                            ? findsOneWidget
                            : findsNothing,
                      );
                    }
                }

                if (badge) {
                  final slot = tester.widget<Positioned>(
                    find.ancestor(
                      of: find.byType(TwBadge),
                      matching: find.byType(Positioned),
                    ),
                  );
                  final movedUp = unknown && content == _Content.image;
                  expect(slot.top, movedUp ? 0 : null);
                  expect(slot.bottom, movedUp ? null : 0);
                }
              },
            );
          }
        }
      }
    }
  }

  for (final brightness in componentBrightnesses) {
    for (final content in [_Content.initials, _Content.placeholder]) {
      testWidgets('Avatar unknown ringed $content ($brightness)', (
        tester,
      ) async {
        final size = AvatarSize.list.dimension;
        await pumpComponent(
          tester,
          Avatar(
            size: size,
            identity: AvatarIdentity.unknown,
            unknownStyle: AvatarUnknownStyle.ringed,
            name: content == _Content.placeholder ? null : 'Moudrý Wlk',
          ),
          brightness: brightness,
        );
        expect(tester.takeException(), isNull);
        final mark = tester.widget<QuestionMark>(find.byType(QuestionMark));
        expect(mark.size, size * Avatar.questionBadgeRatio);
        expect(mark.variant, QuestionMarkVariant.orangeBlackGlyph);
        expect(
          find.text('MW'),
          content == _Content.initials ? findsOneWidget : findsNothing,
        );
        expect(
          find.byWidgetPredicate(
            (w) => w is TwIcon && w.icon == TwIcons.astronaut,
          ),
          content == _Content.placeholder ? findsOneWidget : findsNothing,
        );
      });
    }
  }

  testWidgets('Avatar known ignores unknownStyle', (tester) async {
    await pumpComponent(
      tester,
      const Avatar(name: 'Jan', unknownStyle: AvatarUnknownStyle.ringed),
    );
    expect(find.byType(QuestionMark), findsNothing);
    expect(find.text('J'), findsOneWidget);
  });

  testWidgets('Avatar onTap fires', (tester) async {
    var taps = 0;
    await pumpComponent(tester, Avatar(name: 'Jan', onTap: () => taps++));
    await tester.tap(find.byType(Avatar));
    expect(taps, 1);
  });
}
