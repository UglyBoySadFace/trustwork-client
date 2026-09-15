// ignore_for_file: file_names

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'call_consent_goldens.dart';

/// Light-4: outgoing call ringing at a stranger (formatted ID only, no
/// avatar) with the inline consent card for address (on) + age (off).
///
/// Expected differences from the design PNG:
/// - back arrow (minimize to PiP) in the bar, no status bar;
/// - the caller block sits ~7px lower (plan-12 `CallerHeader` metrics);
/// - the card stroke is Motif Blue at 50% (`ShareSection.strokeFor`);
/// - Material `Switch` scaled into the row (plan-02 `SettingSwitch`); in light
///   the off track is dark grey instead of the design's light blue;
/// - hand-authored handset-decline glyph (plan 02) and the logo shield on
///   "Provide & continue".
void main() {
  testWidgets(
    'tw-on-v0--light-iphone-14-15-pro-4',
    (tester) => callConsentGoldenTest(
      tester,
      slug: 'tw-on-v0--light-iphone-14-15-pro-4',
      brightness: Brightness.light,
    ),
  );
}
