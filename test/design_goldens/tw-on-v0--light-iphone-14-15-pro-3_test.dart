// ignore_for_file: file_names

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'incoming_call_goldens.dart';

/// Light-3: the Dark-2 incoming call in light tokens.
///
/// Expected differences from the design PNG are the same as Dark-2: no
/// Message button (C2 (a)), no country line, "region / state" instead of
/// "city", a TW badge on the avatar, Material glyphs, no status bar.
void main() {
  testWidgets(
    'tw-on-v0--light-iphone-14-15-pro-3',
    (tester) => incomingCallGoldenTest(
      tester,
      slug: 'tw-on-v0--light-iphone-14-15-pro-3',
      brightness: Brightness.light,
    ),
  );
}
