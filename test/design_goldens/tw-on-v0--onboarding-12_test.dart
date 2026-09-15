// Slug file names are required by the design-verify tooling.
// ignore_for_file: file_names

import 'package:flutter/material.dart';

import 'onboarding_goldens.dart';

/// Golden for `design/figma/screens/tw-on-v0--onboarding-12.png`.
///
/// Expected differences (besides those listed in `onboarding_goldens.dart`):
/// - the T&C sentence also links the Privacy Policy (open question 2);
/// - the claim headline is the design placeholder text.
void main() {
  onboardingGoldenTest(
    'tw-on-v0--onboarding-12',
    OnboardingStep.terms,
    brightness: Brightness.light,
  );
}
