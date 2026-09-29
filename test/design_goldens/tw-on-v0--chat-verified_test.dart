// ignore_for_file: file_names

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/pages/chat/events/bubble_meta.dart';
import 'package:fluffychat/pages/chat/events/bubble_tail.dart';
import 'package:fluffychat/pages/chat/events/chat_bubble.dart';
import 'package:fluffychat/pages/chat/events/day_divider.dart';
import 'package:fluffychat/pages/chat/seen_by_row.dart';
import 'chat_verified_goldens.dart';

/// CHAT_verified (375:2896): the thread with the contact typing. The real
/// `ChatPageWithRoom` renders it, header (plan 18) and composer (plan 20)
/// included.
///
/// Expected differences from the design PNG:
/// - no status bar, and no iOS keyboard (system UI; the design shows the
///   keyboard open, which is why it has no composer). The idle composer
///   (plan 20) shows instead, and the reversed timeline hugs it, so the
///   bubbles sit lower than in the frame.
/// - the 18:57 bubble has no tail: only the last bubble of a same-sender
///   group gets one (plan 19 step 2); the frame draws a tail on both.
/// - `en` locale: "Thu 23. 10." and 12-hour times ("6:56 PM") instead of
///   "Čtv. 23. 10." and "18.56".
/// - header: initials instead of the photo (plan 18), and the red "not
///   encrypted" `EncryptionButton` between call and 3dots (the test room is
///   unencrypted), which puts the call glyph 48pt left of the frame's
///   x 323–343. The 48pt row, back arrow (x 10), avatar (53), name (89),
///   divider (y 90) and 3dots (x 368.5) match (verify 2026-09-29 B1/B2).
void main() {
  chatVerifiedGoldenTest(
    slug: 'tw-on-v0--chat-verified',
    typing: true,
    // Frozen tickers: the typing dots rest on the baseline, as drawn.
    frozenTickers: true,
    verify: (tester) async {
      // One divider for the day, blue incoming, navy own bubbles.
      expect(find.byType(DayDivider), findsOneWidget);
      expect(find.text('Thu 23. 10.'), findsOneWidget);
      final tones = tester
          .widgetList<ChatBubble>(find.byType(ChatBubble))
          .map((b) => (b.tone, b.tail))
          .toList();
      // Tree order follows the reversed list: typing footer, then newest
      // first.
      expect(tones, [
        (BubbleTone.contact, true),
        (BubbleTone.own, true),
        (BubbleTone.own, false),
        (BubbleTone.contact, true),
      ]);
      expect(find.byType(BubbleTail), findsNWidgets(3));
      final deliveries = tester
          .widgetList<BubbleMeta>(find.byType(BubbleMeta))
          .map((m) => m.delivery)
          .toList();
      expect(deliveries, [
        BubbleDelivery.sent,
        BubbleDelivery.read,
        BubbleDelivery.none,
      ]);
      // A DM: the ticks carry the read state, no seen-by avatars.
      expect(find.byType(SeenByRow), findsNothing);
      expect(find.text('●'), findsNWidgets(3));
    },
  );
}
