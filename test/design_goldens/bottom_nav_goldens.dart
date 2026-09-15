import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/widgets/layouts/trustwork_background.dart';
import 'package:fluffychat/widgets/trustwork/bottom_nav_new.dart';
import 'golden_harness.dart';

const _frame = Size(393, 852);

/// Home-indicator gap under the bar in `Testing_only` (772 + 59 → 852).
const _bottomInset = 21.0;

/// Golden of [BottomNavNew] (Chats selected) over the background, as laid
/// out by the tab shell.
void bottomNavGoldenTest({
  required String slug,
  required Brightness brightness,
}) {
  testWidgets(slug, (tester) async {
    await pumpDesignFrame(
      tester,
      Scaffold(
        backgroundColor: Colors.transparent,
        body: TrustworkBackground(
          child: Column(
            children: [
              const Spacer(),
              BottomNavNew(current: BottomTab.chats, onSelect: (_) {}),
              const SizedBox(height: _bottomInset),
            ],
          ),
        ),
      ),
      frame: _frame,
      brightness: brightness,
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$slug.png'),
    );
  });
}
