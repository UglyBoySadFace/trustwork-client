import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'golden_harness.dart';

/// Sanity golden for the foundation: background gradient, nav bar colour,
/// bundled Plus Jakarta Sans and Material Icons. Compare by eye with
/// `design/figma/screens/assets-components--testing-{only,light}.png`.
class _TestingFrame extends StatelessWidget {
  const _TestingFrame();

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final fg = Theme.of(context).brightness == Brightness.dark
        ? tokens.white
        : tokens.onSurfaceStrong;
    Widget tab(IconData icon, String label) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: fg, size: 22),
        const SizedBox(height: 4),
        Text(label, style: tokens.btnNamesTxt.copyWith(color: fg)),
      ],
    );
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(gradient: tokens.bgGrad),
        child: Column(
          children: [
            const Spacer(),
            Container(
              height: 59,
              color: tokens.navBarBottom,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  tab(Icons.call, 'Calls'),
                  tab(Icons.chat_bubble, 'Chats'),
                  tab(Icons.account_circle, 'My Info'),
                ],
              ),
            ),
            const SizedBox(height: 21),
          ],
        ),
      ),
    );
  }
}

void main() {
  const frame = Size(393, 852);

  testWidgets('testing-only (dark)', (tester) async {
    await pumpDesignFrame(tester, const _TestingFrame(), frame: frame);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/assets-components--testing-only.png'),
    );
  });

  testWidgets('testing-light (light)', (tester) async {
    await pumpDesignFrame(
      tester,
      const _TestingFrame(),
      frame: frame,
      brightness: Brightness.light,
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/assets-components--testing-light.png'),
    );
  });
}
