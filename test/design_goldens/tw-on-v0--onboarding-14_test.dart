// Slug file names are required by the design-verify tooling.
// ignore_for_file: file_names

import 'package:flutter/material.dart';

import 'onboarding_goldens.dart';

/// Golden for `design/figma/screens/tw-on-v0--onboarding-14.png`.
///
/// Expected differences (besides those listed in `onboarding_goldens.dart`):
/// - the Czech flag emoji has no glyph in tests and renders as a box.
void main() {
  onboardingGoldenTest(
    'tw-on-v0--onboarding-14',
    OnboardingStep.phone,
    brightness: Brightness.light,
    filled: true,
  );
}
