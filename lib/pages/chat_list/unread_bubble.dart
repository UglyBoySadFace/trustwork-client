import 'package:flutter/material.dart';

import 'package:matrix/matrix.dart';

import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/config/trustwork_tokens.dart';

/// Unread pill of `CONTACT_list`. Bound to a [room] (highlight = error,
/// notifications / marked unread = primary, unread without count = dot), or a
/// fixed [count] via [UnreadBubble.count]. [orange] paints the unknown
/// (pending request) tone.
class UnreadBubble extends StatelessWidget {
  final Room? room;
  final int? count;
  final bool orange;

  const UnreadBubble({required Room this.room, this.orange = false, super.key})
    : count = null;

  const UnreadBubble.count(int this.count, {this.orange = false, super.key})
    : room = null;

  /// Pill with the count (Figma 9 high / 7px, enlarged with the list rows).
  static const double height = 20;
  static const double dotSize = 10;
  static const double fontSize = 12;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = TrustworkTokens.of(context);
    final room = this.room;
    final notificationCount = room?.notificationCount ?? count!;
    final hasNotifications = notificationCount > 0;
    final markedUnread = room?.markedUnread ?? false;
    final unread = room == null
        ? hasNotifications
        : room.isUnread || room.hasNewMessages;
    final highlight = (room?.highlightCount ?? 0) > 0;
    final showCount = hasNotifications || markedUnread;
    final size = !(unread || hasNotifications)
        ? 0.0
        : showCount
        ? height
        : dotSize;

    return AnimatedContainer(
      duration: FluffyThemes.animationDuration,
      curve: FluffyThemes.animationCurve,
      height: size,
      constraints: BoxConstraints(minWidth: size),
      padding: EdgeInsets.symmetric(horizontal: size > 0 ? 6 : 0),
      decoration: BoxDecoration(
        gradient: orange ? tokens.orangeGrad : null,
        color: orange
            ? null
            : highlight
            ? theme.colorScheme.error
            : showCount
            ? theme.colorScheme.primary
            : theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(tokens.radiusPill),
      ),
      child: showCount && size > 0
          ? Center(
              widthFactor: 1,
              child: Text(
                notificationCount.toString(),
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  fontFamily: TrustworkTokens.uiFontFamily,
                  color: orange
                      ? tokens.white
                      : highlight
                      ? theme.colorScheme.onError
                      : hasNotifications
                      ? theme.colorScheme.onPrimary
                      : theme.colorScheme.onPrimaryContainer,
                  fontSize: fontSize,
                  fontWeight: FontWeight.w500,
                  height: 1,
                ),
                textAlign: .center,
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}
