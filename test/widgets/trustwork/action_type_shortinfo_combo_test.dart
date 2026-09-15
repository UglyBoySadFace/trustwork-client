import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/trustwork/action_type_shortinfo_combo.dart';
import 'package:fluffychat/widgets/trustwork/contact_list_row.dart';
import 'trustwork_test_app.dart';

void main() {
  const actionTypes = [
    'Direct message',
    'Group chat',
    'Missed call',
    'Outgoing call',
    'Incoming call',
  ];
  for (final brightness in componentBrightnesses) {
    for (final actionType in actionTypes) {
      testWidgets('ActionTypeShortinfoCombo $actionType ($brightness)', (
        tester,
      ) async {
        var taps = 0;
        await pumpComponent(
          tester,
          SizedBox(
            width: 393,
            child: ActionTypeShortinfoCombo(
              avatar: Avatar(size: AvatarSize.list.dimension),
              actionType: actionType,
              preview:
                  'Perfect, thanks for sorting that out. Perfect, thanks for '
                  'sorting that out.',
              timeLabel: 'Yesterday',
              onTap: () => taps++,
            ),
          ),
          brightness: brightness,
        );
        expect(tester.takeException(), isNull);
        expect(find.text(actionType, findRichText: true), findsOneWidget);
        expect(find.text('Yesterday'), findsOneWidget);
        final row = tester.widget<ContactListRow>(find.byType(ContactListRow));
        expect(row.previewMaxLines, 1);
        expect(row.unknown, isFalse);
        await tester.tap(find.byType(ActionTypeShortinfoCombo));
        expect(taps, 1);
      });
    }
  }
}
