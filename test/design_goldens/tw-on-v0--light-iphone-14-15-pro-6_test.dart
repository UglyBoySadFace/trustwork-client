// ignore_for_file: file_names

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'post_call_summary_goldens.dart';

/// Light-6: Dark-4 in light colours.
///
/// Expected differences from the design PNG: as Dark-4 (no status bar,
/// plan-12 header metrics, substitute glyphs, `RadioListTile` metrics); the
/// caller block is dimmed slightly (85%) rather than per element.
void main() {
  testWidgets(
    'tw-on-v0--light-iphone-14-15-pro-6',
    (tester) => postCallSummaryGoldenTest(
      tester,
      slug: 'tw-on-v0--light-iphone-14-15-pro-6',
      brightness: Brightness.light,
    ),
  );
}
