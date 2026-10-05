// ignore_for_file: file_names

import 'package:flutter/widgets.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/pages/chat/events/chat_bubble.dart';
import 'package:fluffychat/pages/chat/events/image_bubble.dart';
import 'package:fluffychat/widgets/mxc_image.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'chat_verified_goldens.dart';

const _text = 'A když se něco vloží tak se objeví odeslat';

/// CHAT_verified-6 (405:2322): an own image with a caption, and text in the
/// composer. "+" stays; the round send replaces camera and microphone.
///
/// Expected differences from the design PNG:
/// - a stand-in photo (`assets/chat_photo.jpg`) for the design's product
///   shot. It is drawn at the frame's 205pt, in a 221pt bubble.
/// - the time and ticks end at the image's edge (x 375 minus the 8pt
///   padding); the frame ends them 5pt earlier, at its 200pt text width.
/// - an 18px emoji toggle inside the pill (kept; the design has none).
/// - the composer sits on the 34pt home-indicator inset, 20pt higher than
///   drawn (see -2).
/// - no status bar; header and locale differences as in -2. The
///   reversed timeline hugs the composer.
void main() {
  chatVerifiedGoldenTest(
    slug: 'tw-on-v0--chat-verified-6',
    imageMessage: true,
    composerText: _text,
    verify: (tester) async {
      expect(find.byType(ImageBubble), findsOneWidget);
      // Figma `foto 1`: 205×205 in a 221pt bubble (231 with the tail slot).
      expect(
        tester.getSize(
          find.descendant(
            of: find.byType(ImageBubble),
            matching: find.byType(MxcImage),
          ),
        ),
        const Size(205, 205),
      );
      expect(
        tester
            .getSize(
              find.ancestor(
                of: find.byType(ImageBubble),
                matching: find.byType(ChatBubble),
              ),
            )
            .width,
        231,
      );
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
