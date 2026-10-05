// ignore_for_file: file_names

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/pages/chat/attach_tray.dart';
import 'package:fluffychat/widgets/trustwork/basic_button.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'chat_verified_goldens.dart';

/// CHAT_verified-3 (405:2498): "+" tapped. The keyboard is closed, "+" turns
/// green and the tray of four outlined pills (gallery, camera, voice,
/// document) opens under the composer, each with its label under it.
///
/// Expected differences from the design PNG:
/// - "+" is `tokens.accept` (#009C0A), the design's raw #00B40C (plan 02
///   precedent).
/// - an 18px emoji toggle inside the pill (kept; the design has none).
/// - the pills start at x 40.5 (frame: 41); "+" at x 16 (frame: 17).
/// - four pills, not the frame's five (no location or poll; video stays in
///   the camera menu), labelled Gallery / Camera / Voice message / Send
///   file. The pills keep their 66×34 size (frame: 46×26).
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
      expect(find.byType(BasicButton), findsNWidgets(4));
      expect(tester.getSize(find.byType(AttachTray)).height, AttachTray.height);
      // The labels push the composer up. The 2026-10-04 frame draws
      // msg_field at y 680; ours sits ~6px higher because the pills keep
      // their 34px height (the frame's are 26px).
      const labels = AttachTray.labelGap + AttachTray.labelHeight;
      expect(
        tester.getTopLeft(find.byType(AttachTray)).dy,
        moreOrLessEquals(751 - labels),
      );
      final pill = tester.getTopLeft(find.byType(BasicButton).first);
      expect(pill.dx, 40.5);
      expect(pill.dy, moreOrLessEquals(767 - labels));
      expect(find.text('Gallery'), findsOneWidget);
    },
  );
}
