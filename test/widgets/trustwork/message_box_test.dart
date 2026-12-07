import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/widgets/adaptive_dialogs/show_ok_cancel_alert_dialog.dart';
import 'package:fluffychat/widgets/trustwork/message_box.dart';
import 'trustwork_test_app.dart';

void main() {
  for (final brightness in componentBrightnesses) {
    testWidgets('MessageBox OK + Cancel answers ($brightness)', (tester) async {
      OkCancelResult? result;
      await pumpComponent(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await showMessageBox(
              context: context,
              title: 'Remove user',
              message: 'Are you sure?',
              okLabel: 'Yes, remove',
            ),
            child: const Text('open'),
          ),
        ),
        brightness: brightness,
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Remove user'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);

      await tester.tap(find.byKey(const Key('MessageBoxCancel')));
      await tester.pumpAndSettle();
      expect(result, OkCancelResult.cancel);

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yes, remove'));
      await tester.pumpAndSettle();
      expect(result, OkCancelResult.ok);
    });

    testWidgets('MessageBox single button ($brightness)', (tester) async {
      OkCancelResult? result;
      await pumpComponent(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await showMessageBoxOk(
              context: context,
              title: 'User invited',
            ),
            child: const Text('open'),
          ),
        ),
        brightness: brightness,
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('MessageBoxCancel')), findsNothing);
      await tester.tap(find.byKey(const Key('MessageBoxOk')));
      await tester.pumpAndSettle();
      expect(result, OkCancelResult.ok);
    });
  }
}
