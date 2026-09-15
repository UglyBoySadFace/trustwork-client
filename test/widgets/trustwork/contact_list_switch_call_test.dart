import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/pages/chat_list/unread_bubble.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/trustwork/contact_list_row.dart';
import 'package:fluffychat/widgets/trustwork/contact_list_switch_call.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'trustwork_test_app.dart';

void main() {
  for (final brightness in componentBrightnesses) {
    for (final missed in [0, 2]) {
      for (final callable in [false, true]) {
        testWidgets('ContactListSwitchCall missed=$missed callable=$callable '
            '($brightness)', (tester) async {
          var calls = 0;
          await pumpComponent(
            tester,
            SizedBox(
              width: 393,
              child: ContactListRow(
                avatar: Avatar(size: AvatarSize.list.dimension),
                name: 'John Doe',
                preview: 'Missed call · 14:05',
                trailingOverride: ContactListSwitchCall(
                  dateLabel: 'Yesterday',
                  missedCount: missed,
                  onCall: callable ? () => calls++ : null,
                ),
              ),
            ),
            brightness: brightness,
          );
          expect(tester.takeException(), isNull);

          expect(find.text('Yesterday'), findsOneWidget);
          expect(
            find.byType(UnreadBubble),
            missed > 0 ? findsOneWidget : findsNothing,
          );
          if (missed > 0) expect(find.text('$missed'), findsOneWidget);

          final tokens = TrustworkTokens.of(
            tester.element(find.byType(ContactListSwitchCall)),
          );
          final handset = tester.widget<TwIcon>(
            find.descendant(
              of: find.byType(ContactListSwitchCall),
              matching: find.byType(TwIcon),
            ),
          );
          expect(handset.icon, TwIcons.call);
          expect(
            handset.color,
            ContactListSwitchCall.handsetColorFor(tokens, brightness),
          );

          final tapTarget = find.byKey(
            const Key('ContactListSwitchCallHandset'),
          );
          if (callable) {
            await tester.tap(tapTarget);
            expect(calls, 1);
          } else {
            expect(tapTarget, findsNothing);
          }
        });
      }
    }
  }
}
