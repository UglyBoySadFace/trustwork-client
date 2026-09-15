// ignore_for_file: file_names

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/widgets/trustwork/ringing.dart';
import 'golden_harness.dart';

/// `ringing` component set (103x52): the four prototype frames at their
/// Figma positions (68:801 02, 68:802 02, 68:803 03, 68:804 04), static.
///
/// Expected differences: the design PNG draws white glyphs on white (they
/// are invisible there); here they sit on `TOP_darkening` navy so the frames
/// can be compared. Bell and waves are a hand-drawn CustomPainter.
void main() {
  testWidgets('assets-components--ringing', (tester) async {
    const positions = [20.0, 38.0, 54.0, 71.0];
    await pumpDesignFrame(
      tester,
      Builder(
        builder: (context) => ColoredBox(
          color: TrustworkTokens.of(context).topFade,
          child: Stack(
            children: [
              for (var i = 0; i < Ringing.sequence.length; i++)
                Positioned(
                  left: positions[i],
                  top: 20,
                  child: Ringing(animate: false, frame: Ringing.sequence[i]),
                ),
            ],
          ),
        ),
      ),
      frame: const Size(103, 52),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/assets-components--ringing.png'),
    );
  });
}
