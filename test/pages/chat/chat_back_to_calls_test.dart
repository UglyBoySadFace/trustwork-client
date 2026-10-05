import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/widgets/trustwork/upper_navbar.dart';
import '../../design_goldens/chat_verified_goldens.dart';

/// Debug list (Calls 2): a chat opened from the Calls tab goes back to
/// Calls, not to the chat list.
void main() {
  late Client client;

  setUpAll(() async {
    client = await prepareChatVerifiedClient();
  });

  for (final fromCalls in [true, false]) {
    testWidgets(
      'back from a chat opened from '
      '${fromCalls ? 'Calls returns to Calls' : 'the chat list returns there'}',
      (tester) async {
        await pumpChatVerifiedPage(tester, client, backToCalls: fromCalls);
        await tester.tap(find.byType(UpperNavBarBackButton));
        // The pop's transition, then the switch to Calls after it.
        await settleChatPage(tester);
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('Calls'), fromCalls ? findsOneWidget : findsNothing);
        expect(
          find.text('Chat list'),
          fromCalls ? findsNothing : findsOneWidget,
        );
        await disposeChatPage(tester);
      },
    );
  }
}
