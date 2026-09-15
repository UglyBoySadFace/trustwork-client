// ignore_for_file: file_names

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/widgets/layouts/trustwork_background.dart';
import 'golden_harness.dart';

/// `CHAT` is a work area: only the chat background. The golden pumps the
/// background layer `ChatView` puts under its timeline.
///
/// Expected differences from the design PNG: no status bar and no iOS
/// keyboard (system UI). The composer stays keyboard-safe through the
/// Scaffold's default `resizeToAvoidBottomInset`.
void main() {
  testWidgets('tw-on-v0--chat', (tester) async {
    await pumpDesignFrame(
      tester,
      const Scaffold(body: TrustworkBackground()),
      frame: const Size(393, 852),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/tw-on-v0--chat.png'),
    );
  });
}
