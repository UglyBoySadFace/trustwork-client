// ignore_for_file: file_names

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'incoming_call_goldens.dart';

/// Dark-2: incoming call from a stranger with a pending contact request.
///
/// Expected differences from the design PNG:
/// - no Message button (decision C2 (a): never offered to strangers);
/// - no "🇨🇿 CZECH REPUBLIC" line (country shows only when the caller shares
///   it), so the shares head sits ~18px higher;
/// - "region / state — Smíchov" instead of "city — Smíchov" (no city field);
/// - a TW badge on the avatar (`isTrustworkUser`), hand-authored icons
///   (Material incoming-call / error glyphs), no status bar.
void main() {
  testWidgets(
    'tw-on-v0--dark-iphone-14-15-pro-2',
    (tester) => incomingCallGoldenTest(
      tester,
      slug: 'tw-on-v0--dark-iphone-14-15-pro-2',
      brightness: Brightness.dark,
    ),
  );
}
