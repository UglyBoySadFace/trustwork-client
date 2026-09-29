// Slug file names are required by the design-verify tooling.
// ignore_for_file: file_names

import 'package:flutter/material.dart';

import 'onboarding_goldens.dart';

/// Golden for `design/figma/screens/tw-on-v0--onboarding-10.png`.
///
/// Expected differences (besides those listed in `onboarding_goldens.dart`):
/// - the body is the dark frame's copy ("Share your Trustwork ID
///   anywhere…"), not the light frame's "special Trustwork number" text
///   (gate O1: one ARB string, dark wins);
/// - the body shows the bold span "your Trustwork ID anywhere" (gate O3).
void main() {
  onboardingGoldenTest(
    'tw-on-v0--onboarding-10',
    OnboardingStep.benefit2,
    brightness: Brightness.light,
  );
}
