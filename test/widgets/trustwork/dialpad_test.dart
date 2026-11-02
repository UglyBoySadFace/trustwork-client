import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/widgets/trustwork/dialpad.dart';
import '../../design_goldens/golden_harness.dart';

void main() {
  Future<DialpadController> pump(WidgetTester tester) async {
    final controller = DialpadController();
    addTearDown(controller.dispose);
    await pumpDesignFrame(
      tester,
      Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: Dialpad(
            controller: controller,
            hint: 'Enter a Trustwork number',
            action: const Icon(Icons.call),
          ),
        ),
      ),
      frame: const Size(393, 852),
    );
    return controller;
  }

  testWidgets('keys type the number, shown in groups of three', (tester) async {
    final controller = await pump(tester);
    expect(find.text('Enter a Trustwork number'), findsOneWidget);

    for (final key in ['4', '2', '0', '7', '7']) {
      await tester.tap(find.byKey(Key('DialpadKey-$key')));
    }
    await tester.pump();
    expect(controller.value, '42077');
    expect(find.text('420 77'), findsOneWidget);
  });

  testWidgets('backspace removes the last digit, holding it clears all', (
    tester,
  ) async {
    final controller = await pump(tester);
    for (final key in ['1', '2', '3']) {
      await tester.tap(find.byKey(Key('DialpadKey-$key')));
    }
    await tester.tap(find.byKey(const Key('DialpadBackspace')));
    await tester.pump();
    expect(controller.value, '12');

    await tester.longPress(find.byKey(const Key('DialpadBackspace')));
    await tester.pump();
    expect(controller.value, '');
    expect(find.text('Enter a Trustwork number'), findsOneWidget);
  });
}
