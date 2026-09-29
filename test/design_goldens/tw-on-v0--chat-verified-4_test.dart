// ignore_for_file: file_names

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/pages/chat/events/image_bubble.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'chat_verified_goldens.dart';

const _text = 'A když se něco vloží tak se objeví odeslat';

/// CHAT_verified-4 (405:2322): an own image with a caption, and text in the
/// composer. "+" stays; the round send replaces camera and microphone.
///
/// Expected differences from the design PNG:
/// - a stand-in photo (`assets/chat_photo.jpg`) for the design's product
///   shot, drawn 256pt wide (FluffyChat's image limit, plan 19) instead of
///   205, so the bubble is wider and taller.
/// - the field text is Inter Medium (only weight bundled) for Inter Regular.
/// - an 18px emoji toggle inside the pill (kept; the design has none).
/// - the composer sits on the 34pt home-indicator inset, 20pt higher than
///   drawn (see -2).
/// - no status bar; header, locale and tail differences as in -2. The
///   reversed timeline hugs the composer.
void main() {
  chatVerifiedGoldenTest(
    slug: 'tw-on-v0--chat-verified-4',
    imageMessage: true,
    composerText: _text,
    verify: (tester) async {
      expect(find.byType(ImageBubble), findsOneWidget);
      expect(find.text(chatVerifiedImageCaption), findsOneWidget);
      expect(find.text(_text), findsOneWidget);
      expect(find.byTooltip('Send'), findsOneWidget);
      expect(find.byTooltip('Attach'), findsOneWidget);
      final icons = tester
          .widgetList<TwIcon>(find.byType(TwIcon))
          .map((w) => w.icon)
          .toList();
      expect(icons, contains(TwIcons.sendArrow));
      expect(icons, isNot(contains(TwIcons.microphone)));
      expect(icons, isNot(contains(TwIcons.camera)));
    },
  );
}
