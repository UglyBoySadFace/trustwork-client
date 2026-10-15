// ignore_for_file: file_names

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/pages/chat/attach_tray.dart';
import 'package:fluffychat/widgets/trustwork/basic_button.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'chat_verified_goldens.dart';

/// CHAT_verified-3 (405:2498): "+" tapped. The keyboard is closed, "+" turns
/// green and the tray of five outlined pills (picture, location, poll,
/// video, file) opens under the composer, each with its label under it.
///
/// Expected differences from the design PNG:
/// - "+" is `tokens.accept` (#009C0A), the design's raw #00B40C (plan 02
///   precedent).
/// - the composer is WhatsApp-sized (48dp field, 24dp icons, 48dp send /
///   mic circle), not the frame's 27px pill and 18px icons, and has an emoji
///   toggle inside the pill (kept; the design has none).
/// - the pills are 56×36 with 22px icons and 12px labels (frame: ≈48×27,
///   9px), centred in 76px slots (frame: 70). The hand-drawn location, poll,
///   video and paperclip icons approximate the frame's.
/// - no status bar; header and locale differences as in -2. The
///   reversed timeline hugs the composer, so the bubbles sit lower than in
///   the frame.
void main() {
  chatVerifiedGoldenTest(
    slug: 'tw-on-v0--chat-verified-3',
    openTray: true,
    verify: (tester) async {
      final tokens = TrustworkTokens.of(
        tester.element(find.byType(TwIcon).first),
      );
      final plus = tester
          .widgetList<TwIcon>(find.byType(TwIcon))
          .firstWhere((w) => w.icon == TwIcons.add);
      expect(plus.color, tokens.accept);
      expect(find.byType(BasicButton), findsNWidgets(5));
      expect(tester.getSize(find.byType(AttachTray)).height, AttachTray.height);
      // The tray ends on the home-indicator inset (852 − 34) and pushes the
      // composer up by its height.
      final tray = tester.getTopLeft(find.byType(AttachTray));
      expect(tray.dy, moreOrLessEquals(818 - AttachTray.height));
      final pill = tester.getTopLeft(find.byType(BasicButton).first);
      expect(pill.dy, moreOrLessEquals(tray.dy + AttachTray.topPadding));
      for (final label in [
        'Send a picture',
        'Share location',
        'Start a poll',
        'Send a video',
        'Send a file',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
    },
  );
}
