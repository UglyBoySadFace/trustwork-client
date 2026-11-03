import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/pages/chat/events/bubble_meta.dart';
import 'package:fluffychat/pages/chat/events/chat_bubble.dart';
import 'package:fluffychat/pages/chat/events/day_divider.dart';

/// With the font size setting untouched, chat text is WhatsApp-sized:
/// 16 body, 11 time, 12 date label.
void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await AppSettings.init(loadWebConfigFile: false);
  });

  final tokens = TrustworkTokens.dark;

  test('message text is 16 at the default font size', () {
    final style = ChatBubble.textStyle(tokens, color: Colors.white);
    expect(style.fontSize, closeTo(16, 0.01));
  });

  test('message time is 11 at the default font size', () {
    final style = BubbleMeta.timeStyle(tokens, color: Colors.white);
    expect(style.fontSize, closeTo(11, 0.01));
  });

  test('day label is 12 at the default font size', () {
    final style = DayDivider.labelStyle(tokens, Brightness.dark);
    expect(style.fontSize, closeTo(12, 0.01));
  });
}
