import 'package:flutter/material.dart';

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/pages/chat/events/chat_bubble.dart';
import 'package:fluffychat/utils/date_time_extension.dart';

/// The day divider of the chat timeline (Figma 375:2931, a reuse of the
/// `WHAT IS SHARED HEAD` frame): two 80×1 lines in #D9D9D9 at 20% around a
/// 9/600 label in white at 60%, 7px apart. It stands before the first event
/// of each local calendar day.
class DayDivider extends StatelessWidget {
  const DayDivider({super.key, required this.date});

  final DateTime date;

  static const double lineWidth = 80;
  static const double lineAlpha = 0.2;
  static const double labelAlpha = 0.6;

  /// 12 at the default font size, as WhatsApp's date chip (Figma 9).
  static const double labelFontSize = 12 / ChatBubble.defaultFontSizeFactor;
  static const double labelLineHeight = labelFontSize * 1.26;
  static const double labelLetterSpacing = 0.09;
  static const double gap = 7;

  /// Vertical space above and below the 17px row; with the bubbles' own
  /// half-gap this leaves the design's 9px to the first bubble.
  static const double margin = 6;

  /// `#D9D9D9` line colour (raw fill, no named style).
  static const Color lineColor = Color(0xFFD9D9D9);

  /// There are no light chat frames: light mode draws label and lines in
  /// the light foreground (navy) at the same opacities.
  static Color labelColorFor(TrustworkTokens tokens, Brightness brightness) =>
      (brightness == Brightness.dark ? tokens.white : tokens.onSurfaceStrong)
          .withValues(alpha: labelAlpha);

  static Color lineColorFor(TrustworkTokens tokens, Brightness brightness) =>
      (brightness == Brightness.dark ? lineColor : tokens.onSurfaceStrong)
          .withValues(alpha: lineAlpha);

  static TextStyle labelStyle(TrustworkTokens tokens, Brightness brightness) {
    final factor = AppSettings.fontSizeFactor.value;
    return tokens.chat.copyWith(
      fontSize: labelFontSize * factor,
      height: labelLineHeight / labelFontSize,
      letterSpacing: labelLetterSpacing * factor,
      fontWeight: FontWeight.w600,
      color: labelColorFor(tokens, brightness),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final brightness = Theme.of(context).brightness;
    final line = Container(
      width: lineWidth,
      height: 1,
      color: lineColorFor(tokens, brightness),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: margin, horizontal: 8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: gap,
          children: [
            Flexible(child: line),
            Text(
              date.localizedDayDivider(context),
              style: labelStyle(tokens, brightness),
              textAlign: TextAlign.center,
            ),
            Flexible(child: line),
          ],
        ),
      ),
    );
  }
}
