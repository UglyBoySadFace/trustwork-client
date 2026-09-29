// Slug file names are required by the design-verify tooling.
// ignore_for_file: file_names

import 'package:flutter/material.dart';

import 'onboarding_goldens.dart';

/// Golden for `design/figma/screens/tw-on-v0--onboarding-11.png`.
///
/// Expected differences (besides those listed in `onboarding_goldens.dart`):
/// - the body shows the bold span "protect them from online abuse"; the
///   light frame lags the dark one (gate O3).
void main() {
  onboardingGoldenTest(
    'tw-on-v0--onboarding-11',
    OnboardingStep.benefit3,
    brightness: Brightness.light,
  );
}
