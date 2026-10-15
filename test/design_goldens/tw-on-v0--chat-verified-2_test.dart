// ignore_for_file: file_names

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/pages/chat/attach_tray.dart';
import 'package:fluffychat/widgets/trustwork/basic_button.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'chat_verified_goldens.dart';

TwIcon _icon(WidgetTester tester, TwIconData icon) => tester
    .widgetList<TwIcon>(find.byType(TwIcon))
    .singleWhere((w) => w.icon == icon);

/// CHAT_verified-2 (375:3067): the idle composer, "+" · pill field ·
/// camera · microphone, with no container.
///
/// Expected differences from the design PNG:
/// - the composer sits on the 34pt home-indicator inset (row at y ~762);
///   the frame draws it 20pt lower, over the inset (row at y 790). With the
///   tray open (-3) the frame respects the inset, and the positions match.
/// - WhatsApp-sized, not the frame's sizes: a 48dp field with 16sp text,
///   24dp icons in 48dp slots and a 48dp round blue microphone (frame: 27px
///   pill, 18px icons, plain microphone), plus a 24dp emoji toggle inside
///   the pill (kept; the design has none).
/// - no status bar; header differences as in the plain golden (initials,
///   the red "not encrypted" button pushing the call icon 48pt left);
///   `en` locale ("Thu 23. 10.", "6:56 PM"). The reversed timeline hugs the
///   composer, so the bubbles sit lower than in the frame.
void main() {
  chatVerifiedGoldenTest(
    slug: 'tw-on-v0--chat-verified-2',
    verify: (tester) async {
      final tokens = TrustworkTokens.of(
        tester.element(find.byType(TwIcon).first),
      );
      expect(_icon(tester, TwIcons.add).color, tokens.neutralLight);
      expect(_icon(tester, TwIcons.camera).color, tokens.neutralLight);
      expect(_icon(tester, TwIcons.microphone).color, tokens.motifWhite);
      expect(find.byTooltip('Send'), findsNothing);
      expect(find.byType(BasicButton), findsNothing);
      expect(tester.getSize(find.byType(AttachTray)).height, 0);
    },
  );
}
