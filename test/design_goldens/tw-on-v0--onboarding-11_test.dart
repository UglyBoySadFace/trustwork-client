// Slug file names are required by the design-verify tooling.
// ignore_for_file: file_names

import 'package:flutter/material.dart';

import 'onboarding_goldens.dart';

/// Golden for `design/figma/screens/tw-on-v0--onboarding-11.png`.
///
/// Expected differences (besides those listed in `onboarding_goldens.dart`):
/// - the illustration is a placeholder (slide icon with the orange gradient);
///   the design artwork was not exported;
/// - real slide copy instead of the "Benefit N" lorem ipsum.
void main() {
  onboardingGoldenTest(
    'tw-on-v0--onboarding-11',
    OnboardingStep.benefit3,
    brightness: Brightness.light,
  );
}
