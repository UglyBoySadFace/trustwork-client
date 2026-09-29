// ignore_for_file: file_names

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/pages/chat/attach_tray.dart';
import 'package:fluffychat/widgets/trustwork/basic_button.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'chat_verified_goldens.dart';

/// CHAT_verified-3 (405:2498): "+" tapped. The keyboard is closed, "+" turns
/// green and the tray of four outlined pills (gallery, camera, voice,
/// document) opens under the composer.
///
/// Expected differences from the design PNG:
/// - "+" is `tokens.accept` (#009C0A), the design's raw #00B40C (plan 02
///   precedent).
/// - an 18px emoji toggle inside the pill (kept; the design has none).
/// - the pills start at x 40.5 (frame: 41); "+" at x 16 (frame: 17).
/// - no status bar; header, locale and tail differences as in -2. The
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
      // The composer row sits where the frame draws it: msg_field at y 703.
      expect(tester.getTopLeft(find.byType(AttachTray)).dy, 703 + 48);
      expect(
        tester.getTopLeft(find.byType(BasicButton).first),
        const Offset(40.5, 767),
      );
    },
  );
}
