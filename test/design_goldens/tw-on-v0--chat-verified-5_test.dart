// ignore_for_file: file_names

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'chat_verified_goldens.dart';

const _text = 'A když se zadá text, tak se objeví odeslat';

/// CHAT_verified-5 (405:2743): text typed, "+" and the round send.
///
/// Expected differences from the design PNG:
/// - no keyboard: the frame shows the iOS keyboard with the composer right
///   above it (row at y 459). The golden doesn't fake system UI, so the
///   composer sits at the bottom, on the home-indicator inset.
/// - the field text is Inter Medium (only weight bundled) for Inter Regular.
/// - an 18px emoji toggle inside the pill (kept; the design has none).
/// - no status bar; header, locale and tail differences as in -2. The
///   reversed timeline hugs the composer.
void main() {
  chatVerifiedGoldenTest(
    slug: 'tw-on-v0--chat-verified-5',
    composerText: _text,
    verify: (tester) async {
      expect(find.text(_text), findsOneWidget);
      expect(find.byTooltip('Send'), findsOneWidget);
      expect(find.byTooltip('Attach'), findsOneWidget);
      expect(
        tester.widgetList<TwIcon>(find.byType(TwIcon)).map((w) => w.icon),
        isNot(contains(TwIcons.microphone)),
      );
    },
  );
}
