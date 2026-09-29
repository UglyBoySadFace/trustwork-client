// Slug file names are required by the design-verify tooling.
// ignore_for_file: file_names

import 'package:flutter/material.dart';

import 'onboarding_goldens.dart';

/// Golden for `design/figma/screens/tw-on-v0--onboarding-3.png`.
///
/// Expected differences: only those listed in `onboarding_goldens.dart`.
void main() {
  onboardingGoldenTest(
    'tw-on-v0--onboarding-3',
    OnboardingStep.benefit3,
    brightness: Brightness.dark,
  );
}
