import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/widgets/trustwork/chat_start.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'trustwork_test_app.dart';

void main() {
  for (final brightness in componentBrightnesses) {
    for (final tone in ChatStartTone.values) {
      for (final caption in [false, true]) {
        testWidgets('ChatStart $tone caption=$caption ($brightness)', (
          tester,
        ) async {
          var taps = 0;
          await pumpComponent(
            tester,
            ChatStart(tone: tone, caption: caption, onPressed: () => taps++),
            brightness: brightness,
          );
          final tokens = TrustworkTokens.of(
            tester.element(find.byType(ChatStart)),
          );
          final bubble = tester
              .widgetList<TwIcon>(find.byType(TwIcon))
              .firstWhere((i) => i.icon == TwIcons.chatStart);
          expect(bubble.color, ChatStart.colorFor(tokens, tone));
          expect(find.text('Message'), caption ? findsOneWidget : findsNothing);
          await tester.tap(find.byType(ChatStart));
          expect(taps, tone == ChatStartTone.grey ? 0 : 1);
        });
      }
    }
  }
}
