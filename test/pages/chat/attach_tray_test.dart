import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/pages/chat/attach_tray.dart';
import 'package:fluffychat/widgets/trustwork/basic_button.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import '../../widgets/trustwork/trustwork_test_app.dart';

AttachTray _tray(List<String> calls, {bool showLocation = true}) => AttachTray(
  open: true,
  showLocation: showLocation,
  onPicture: () => calls.add('picture'),
  onLocation: () => calls.add('location'),
  onPoll: () => calls.add('poll'),
  onVideo: () => calls.add('video'),
  onFile: () => calls.add('file'),
);

void main() {
  for (final brightness in componentBrightnesses) {
    testWidgets('AttachTray: five outlined pills, each with its action '
        '($brightness)', (tester) async {
      final calls = <String>[];
      await pumpComponent(
        tester,
        SizedBox(width: 393, child: _tray(calls)),
        brightness: brightness,
      );

      expect(tester.getSize(find.byType(AttachTray)).height, AttachTray.height);
      final pills = tester.widgetList<BasicButton>(find.byType(BasicButton));
      expect(pills.map((b) => b.variant).toSet(), {
        BasicButtonVariant.outlinedIcon,
      });
      expect(pills.map((b) => (b.icon! as TwIcon).icon).toList(), [
        TwIcons.pictureDoubleLandscape,
        TwIcons.locationPin,
        TwIcons.pollBars,
        TwIcons.videoCamera,
        TwIcons.paperclip,
      ]);
      // Pills centred in equal slots, 16px under the composer.
      const slot = AttachTray.maxSlotWidth;
      final first = tester.getCenter(find.byType(BasicButton).first);
      final last = tester.getCenter(find.byType(BasicButton).last);
      final tray = tester.getTopLeft(find.byType(AttachTray));
      expect(
        tester.getTopLeft(find.byType(BasicButton).first).dy - tray.dy,
        AttachTray.topPadding,
      );
      expect(last.dx - first.dx, 4 * slot);
      expect(first.dx - tray.dx, (393 - 5 * slot) / 2 + slot / 2);

      for (final pill in find.byType(BasicButton).evaluate().toList()) {
        await tester.tap(find.byWidget(pill.widget));
      }
      expect(calls, ['picture', 'location', 'poll', 'video', 'file']);
      // Each pill has its label 6px under it, in the pill's colour.
      for (final label in [
        'Send a picture',
        'Share location',
        'Start a poll',
        'Send a video',
        'Send a file',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
      final label = tester.widget<Text>(find.text('Send a picture'));
      final firstPill = find.byType(BasicButton).first;
      expect(
        tester.getTopLeft(find.text('Send a picture')).dy,
        tester.getBottomLeft(firstPill).dy + AttachTray.labelGap,
      );
      expect(
        label.style?.color,
        BasicButton.outlinedColorFor(
          TrustworkTokens.of(tester.element(firstPill)),
          brightness,
        ),
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('AttachTray fits five pills on a 360dp phone', (tester) async {
    await pumpComponent(tester, SizedBox(width: 344, child: _tray([])));
    expect(find.byType(BasicButton), findsNWidgets(5));
    expect(
      tester.getTopRight(find.byType(BasicButton).last).dx -
          tester.getTopLeft(find.byType(BasicButton).first).dx,
      lessThanOrEqualTo(344),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('AttachTray without location', (tester) async {
    await pumpComponent(tester, _tray([], showLocation: false));
    expect(
      tester
          .widgetList<BasicButton>(find.byType(BasicButton))
          .map((b) => (b.icon! as TwIcon).icon),
      [
        TwIcons.pictureDoubleLandscape,
        TwIcons.pollBars,
        TwIcons.videoCamera,
        TwIcons.paperclip,
      ],
    );
  });

  testWidgets('closed AttachTray builds no pills', (tester) async {
    await pumpComponent(
      tester,
      AttachTray(
        open: false,
        onPicture: () {},
        onLocation: () {},
        onPoll: () {},
        onVideo: () {},
        onFile: () {},
      ),
    );
    expect(find.byType(BasicButton), findsNothing);
    expect(tester.getSize(find.byType(AttachTray)).height, 0);
  });
}
