import 'package:flutter/material.dart';

import 'package:matrix/matrix.dart';

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'chat_bubble.dart';

/// What the slot after the time shows on an own bubble.
enum BubbleDelivery {
  /// Incoming bubbles, and own text messages still in flight: time only.
  none,

  /// An own file upload in flight: a small spinner.
  sending,

  /// An own message that failed to send: the error icon.
  error,

  /// Sent, not read yet: grey double tick.
  sent,

  /// Read by the other side: blue double tick.
  read,
}

/// The delivery state of [event] for its meta row. Only own messages have
/// one; `read` follows [isReadByOthers].
BubbleDelivery bubbleDeliveryOf(Event event, {required List<Event> events}) {
  if (event.senderId != event.room.client.userID) return BubbleDelivery.none;
  if (event.status == EventStatus.error) return BubbleDelivery.error;
  if (event.fileSendingStatus != null) return BubbleDelivery.sending;
  if (event.status.isSending) return BubbleDelivery.none;
  return isReadByOthers(event, events: events)
      ? BubbleDelivery.read
      : BubbleDelivery.sent;
}

/// Whether the other side has read [event]: in a DM the partner
/// (`directChatMatrixID`), elsewhere any other member. Read means their
/// latest `m.read` receipt (global or main thread) points at [event] or at
/// a newer event of [events] (the timeline, newest first). When the
/// receipt's event isn't loaded, the receipt's timestamp decides.
bool isReadByOthers(Event event, {required List<Event> events}) {
  final room = event.room;
  final ownId = room.client.userID;
  final partner = room.directChatMatrixID;
  final receipts = room.receiptState;
  final candidates = [
    ...receipts.global.otherUsers.entries,
    ...?receipts.mainThread?.otherUsers.entries,
  ];
  int? eventIndex;
  for (final MapEntry(key: userId, value: receipt) in candidates) {
    if (userId == ownId) continue;
    if (partner != null && userId != partner) continue;
    if (receipt.eventId == event.eventId) return true;
    eventIndex ??= events.indexWhere((e) => e.eventId == event.eventId);
    final receiptIndex = events.indexWhere((e) => e.eventId == receipt.eventId);
    if (receiptIndex != -1 && eventIndex != -1) {
      if (receiptIndex <= eventIndex) return true;
      continue;
    }
    if (receipt.ts >= event.originServerTs.millisecondsSinceEpoch) return true;
  }
  return false;
}

/// The time and delivery row inside a bubble (Figma 375:2914): `HH:mm`
/// and, on own bubbles, a double tick after it. 11 at the default font size,
/// as WhatsApp (Figma 6); all sizes scale with `fontSizeFactor`.
class BubbleMeta extends StatelessWidget {
  const BubbleMeta({
    super.key,
    required this.time,
    required this.tone,
    this.delivery = BubbleDelivery.none,
    this.color,
  });

  final String time;
  final BubbleTone tone;
  final BubbleDelivery delivery;

  /// Overrides the time colour, and the error icon's (which is red by
  /// default): for a failed own message on its red bubble, or content drawn
  /// without a bubble. The ticks keep their read/unread colours.
  final Color? color;

  static const double fontSize = 11 / ChatBubble.defaultFontSizeFactor;
  static const double lineHeight = fontSize * 1.26;
  static const double letterSpacing = 0;
  static const double tickSize = 14 / ChatBubble.defaultFontSizeFactor;
  static const double gap = 3;

  /// The time style: Plus Jakarta Sans /400 (no named token), scaled.
  static TextStyle timeStyle(TrustworkTokens tokens, {required Color color}) {
    final factor = AppSettings.fontSizeFactor.value;
    return tokens.chat.copyWith(
      color: color,
      fontSize: fontSize * factor,
      height: lineHeight / fontSize,
      letterSpacing: letterSpacing * factor,
      fontWeight: FontWeight.w400,
    );
  }

  static Color tickColorFor(BubbleDelivery delivery, TrustworkTokens tokens) =>
      delivery == BubbleDelivery.read ? tokens.infoCall : tokens.neutralDark2;

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final factor = AppSettings.fontSizeFactor.value;
    final slot = tickSize * factor;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: gap * factor,
      children: [
        Text(
          time,
          style: timeStyle(
            tokens,
            color: color ?? ChatBubble.timeColorFor(tone, tokens),
          ),
        ),
        if (delivery == BubbleDelivery.sending)
          SizedBox.square(
            dimension: slot,
            child: CircularProgressIndicator.adaptive(
              strokeWidth: 1,
              valueColor: AlwaysStoppedAnimation(tokens.neutralDark2),
            ),
          )
        else if (delivery == BubbleDelivery.error)
          Icon(
            Icons.error,
            size: slot + 2 * factor,
            color: color ?? tokens.decline,
          )
        else if (delivery != BubbleDelivery.none)
          TwIcon(
            TwIcons.checkDouble,
            size: slot,
            color: tickColorFor(delivery, tokens),
          ),
      ],
    );
  }
}
