// Slug file names are required by the design-verify tooling.
// ignore_for_file: file_names

import 'package:flutter/material.dart';

import 'onboarding_goldens.dart';

/// Golden for `design/figma/screens/tw-on-v0--onboarding-12.png`.
///
/// Expected differences (besides those listed in `onboarding_goldens.dart`):
/// - the T&C sentence also links the Privacy Policy (plan 07, open
///   question 2). That adds a line, so the sentence starts one line higher;
/// - the headline is the final copy, laid out as in the dark frame `-4`
///   (headline at y=258; T&C sentence and button 24px lower). This light
///   frame wasn't updated in Figma and still shows the placeholder claim and
///   the old spacing (gate O3: one ARB string, dark wins).
void main() {
  onboardingGoldenTest(
    'tw-on-v0--onboarding-12',
    OnboardingStep.terms,
    brightness: Brightness.light,
  );
}
