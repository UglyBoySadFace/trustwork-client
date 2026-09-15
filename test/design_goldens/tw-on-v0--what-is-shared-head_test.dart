// ignore_for_file: file_names

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'post_call_summary_goldens.dart';

/// WHAT IS SHARED HEAD: the declined banner alone at 350x46, light theme
/// (the fragment PNG is on white). The design fragment's text is lighter
/// (its own flattened opacity); the golden uses the Light-6 banner colours.
void main() {
  testWidgets(
    'tw-on-v0--what-is-shared-head',
    (tester) => declinedBannerGoldenTest(
      tester,
      slug: 'tw-on-v0--what-is-shared-head',
      brightness: Brightness.light,
    ),
  );
}
