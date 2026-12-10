import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/pages/dialer/data_sharing_request_sheet.dart';
import 'package:fluffychat/utils/data_sharing/shareable_field.dart';
import '../../design_goldens/golden_harness.dart';

/// Requester side of an incoming call: the sheet only picks the fields. The
/// result shows on the call screen, so the sheet closes on "Send request".
void main() {
  Future<List<Set<ShareableField>?>> openSheet(WidgetTester tester) async {
    final results = <Set<ShareableField>?>[];
    await pumpDesignFrame(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async => results.add(
              await showModalBottomSheet<Set<ShareableField>>(
                context: context,
                isScrollControlled: true,
                builder: (_) => const DataSharingRequestSheet(),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
      frame: const Size(393, 852),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return results;
  }

  testWidgets('send pops the picked fields and closes the sheet', (
    tester,
  ) async {
    final results = await openSheet(tester);
    final send = find.widgetWithText(FilledButton, 'Send request');
    expect(tester.widget<FilledButton>(send).onPressed, isNull);

    await tester.tap(find.text('Full address'));
    await tester.pump();
    await tester.tap(send);
    await tester.pumpAndSettle();

    expect(results, [
      {ShareableField.streetFull},
    ]);
    expect(find.byType(DataSharingRequestSheet), findsNothing);
    // Nothing is shown in a popup: no waiting or result state in the sheet.
    expect(find.text('Shared details'), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('cancel pops null', (tester) async {
    final results = await openSheet(tester);
    await tester.tap(find.text('Full address'));
    await tester.pump();
    await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel'));
    await tester.pumpAndSettle();
    expect(results, [null]);
  });
}
