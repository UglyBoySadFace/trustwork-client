// Slug file names are required by the design-verify tooling.
// ignore_for_file: file_names

import 'package:flutter/material.dart';

import 'onboarding_goldens.dart';

/// Golden for `design/figma/screens/tw-on-v0--onboarding-6.png`.
///
/// Expected differences (besides those listed in `onboarding_goldens.dart`):
/// - the body shows the bold span "everyone is verified"; the light frame
///   lags the dark one, which is the source of truth for emphasis (gate O3).
void main() {
  onboardingGoldenTest(
    'tw-on-v0--onboarding-6',
    OnboardingStep.benefit1,
    brightness: Brightness.light,
  );
}
