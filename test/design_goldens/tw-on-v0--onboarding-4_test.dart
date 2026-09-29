// Slug file names are required by the design-verify tooling.
// ignore_for_file: file_names

import 'package:flutter/material.dart';

import 'onboarding_goldens.dart';

/// Golden for `design/figma/screens/tw-on-v0--onboarding-4.png`.
///
/// Expected differences (besides those listed in `onboarding_goldens.dart`):
/// - the T&C sentence also links the Privacy Policy (plan 07, open
///   question 2). That adds a line, so the sentence starts one line higher.
void main() {
  onboardingGoldenTest(
    'tw-on-v0--onboarding-4',
    OnboardingStep.terms,
    brightness: Brightness.dark,
  );
}
