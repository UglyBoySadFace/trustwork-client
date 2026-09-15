import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/widgets/trustwork/ringing.dart';
import 'trustwork_test_app.dart';

RingingFrame _paintedFrame(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(
    find.descendant(
      of: find.byType(Ringing),
      matching: find.byType(CustomPaint),
    ),
  );
  return (paint.painter! as RingingPainter).frame;
}

void main() {
  test('frameAt follows the prototype loop 02 → 02 → 03 → 04', () {
    const step = Ringing.stepDuration;
    expect(Ringing.frameAt(Duration.zero), RingingFrame.ringing02);
    expect(Ringing.frameAt(step), RingingFrame.ringing02);
    expect(Ringing.frameAt(step * 2), RingingFrame.ringing03);
    expect(Ringing.frameAt(step * 3), RingingFrame.ringing04);
    expect(Ringing.frameAt(step * 4), RingingFrame.ringing02);
  });

  test('painter waves per frame', () {
    const white = Color(0xFFFFFFFF);
    const f02 = RingingPainter(frame: RingingFrame.ringing02, color: white);
    const f03 = RingingPainter(frame: RingingFrame.ringing03, color: white);
    const f04 = RingingPainter(frame: RingingFrame.ringing04, color: white);
    expect((f02.showInnerWaves, f02.showOuterWaves), (true, true));
    expect((f03.showInnerWaves, f03.showOuterWaves), (false, false));
    expect((f04.showInnerWaves, f04.showOuterWaves), (true, false));
  });

  for (final brightness in componentBrightnesses) {
    for (final frame in RingingFrame.values) {
      testWidgets('static $frame ($brightness)', (tester) async {
        await pumpComponent(
          tester,
          Ringing(animate: false, frame: frame, size: 24),
          brightness: brightness,
        );
        expect(_paintedFrame(tester), frame);
      });
    }
  }

  testWidgets('animates through the loop', (tester) async {
    // Pumped manually: the repeating controller never settles.
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [TrustworkTokens.dark]),
        home: const Center(child: Ringing()),
      ),
    );
    expect(_paintedFrame(tester), RingingFrame.ringing02);
    await tester.pump(const Duration(milliseconds: 450));
    expect(_paintedFrame(tester), RingingFrame.ringing03);
    await tester.pump(const Duration(milliseconds: 200));
    expect(_paintedFrame(tester), RingingFrame.ringing04);
    await tester.pump(const Duration(milliseconds: 200));
    expect(_paintedFrame(tester), RingingFrame.ringing02);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
