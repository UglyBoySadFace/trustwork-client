// ignore_for_file: file_names

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'post_call_summary_goldens.dart';

/// Dark-4: the requester's post-call summary after the other side declined
/// the address request (stranger with a call-to-connect request, so Block
/// is offered).
///
/// Expected differences from the design PNG:
/// - no status bar;
/// - plan-12 `CallerHeader` metrics: 96px avatar (design ~71px) with the TW
///   badge and no white ring, so the caller block is ~24px taller; the gap
///   to the banner is tightened to compensate, and the banner and the rest
///   still sit ~14px lower; the flag emoji is omitted from the country line;
/// - the banner's cross and the Block handset are filled glyphs (design:
///   outlines) and the dark banner text is full red (design: dimmer);
/// - Done is the 44.5px `BasicButton` (design ~37px);
/// - Material phone_disabled glyph in the pill, logo shield on "No action"
///   and the plan-02 handset glyph on Block;
/// - `RadioListTile` row metrics.
void main() {
  testWidgets(
    'tw-on-v0--dark-iphone-14-15-pro-4',
    (tester) => postCallSummaryGoldenTest(
      tester,
      slug: 'tw-on-v0--dark-iphone-14-15-pro-4',
      brightness: Brightness.dark,
    ),
  );
}
