import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/pages/chat/attach_tray.dart';
import 'package:fluffychat/widgets/trustwork/basic_button.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import '../../widgets/trustwork/trustwork_test_app.dart';

void main() {
  for (final brightness in componentBrightnesses) {
    testWidgets('AttachTray: four outlined pills, each with its action '
        '($brightness)', (tester) async {
      final calls = <String>[];
      BuildContext? cameraAnchor;
      await pumpComponent(
        tester,
        SizedBox(
          width: 393,
          child: AttachTray(
            open: true,
            onGallery: () => calls.add('gallery'),
            onCamera: (anchor) {
              cameraAnchor = anchor;
              calls.add('camera');
            },
            onVoice: () => calls.add('voice'),
            onDocument: () => calls.add('document'),
          ),
        ),
        brightness: brightness,
      );

      expect(tester.getSize(find.byType(AttachTray)).height, AttachTray.height);
      final pills = tester.widgetList<BasicButton>(find.byType(BasicButton));
      expect(pills.map((b) => b.variant).toSet(), {
        BasicButtonVariant.outlinedIcon,
      });
      expect(pills.map((b) => (b.icon! as TwIcon).icon).toList(), [
        TwIcons.pictureDoubleLandscape,
        TwIcons.camera,
        TwIcons.microphone,
        TwIcons.commonFileText,
      ]);
      // 66px pills 16px apart, centred, 16px under the composer.
      final first = tester.getTopLeft(find.byType(BasicButton).first);
      final last = tester.getTopRight(find.byType(BasicButton).last);
      final tray = tester.getTopLeft(find.byType(AttachTray));
      expect(first.dy - tray.dy, AttachTray.topPadding);
      expect(last.dx - first.dx, 4 * BasicButton.outlinedWidth + 3 * 16);
      expect(first.dx - tray.dx, (393 - (last.dx - first.dx)) / 2);

      for (final pill in find.byType(BasicButton).evaluate().toList()) {
        await tester.tap(find.byWidget(pill.widget));
      }
      expect(calls, ['gallery', 'camera', 'voice', 'document']);
      // Each pill has its label 6px under it, in the pill's colour.
      for (final label in ['Gallery', 'Camera', 'Voice message', 'Send file']) {
        expect(find.text(label), findsOneWidget);
      }
      final label = tester.widget<Text>(find.text('Gallery'));
      final firstPill = find.byType(BasicButton).first;
      expect(
        tester.getTopLeft(find.text('Gallery')).dy,
        tester.getBottomLeft(firstPill).dy + AttachTray.labelGap,
      );
      expect(
        label.style?.color,
        BasicButton.outlinedColorFor(
          TrustworkTokens.of(tester.element(firstPill)),
          brightness,
        ),
      );
      // The camera menu is anchored on the pill.
      expect(
        cameraAnchor?.findAncestorWidgetOfExactType<AttachTray>(),
        isNotNull,
      );
    });
  }

  testWidgets('AttachTray without camera or voice', (tester) async {
    await pumpComponent(
      tester,
      AttachTray(
        open: true,
        showCamera: false,
        showVoice: false,
        onGallery: () {},
        onCamera: (_) {},
        onVoice: () {},
        onDocument: () {},
      ),
    );
    expect(
      tester
          .widgetList<BasicButton>(find.byType(BasicButton))
          .map((b) => (b.icon! as TwIcon).icon),
      [TwIcons.pictureDoubleLandscape, TwIcons.commonFileText],
    );
  });

  testWidgets('closed AttachTray builds no pills', (tester) async {
    await pumpComponent(
      tester,
      AttachTray(
        open: false,
        onGallery: () {},
        onCamera: (_) {},
        onVoice: () {},
        onDocument: () {},
      ),
    );
    expect(find.byType(BasicButton), findsNothing);
    expect(tester.getSize(find.byType(AttachTray)).height, 0);
  });
}
