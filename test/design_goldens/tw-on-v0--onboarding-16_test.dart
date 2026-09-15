// Slug file names are required by the design-verify tooling.
// ignore_for_file: file_names

import 'package:flutter/material.dart';

import 'onboarding_goldens.dart';

/// Golden for `design/figma/screens/tw-on-v0--onboarding-16.png`.
///
/// Expected differences (besides those listed in `onboarding_goldens.dart`):
/// - decision C1 (a): this is the EMAIL code step, so the instruction reads
///   "we’ve sent to" plus the email address instead of "to your phone";
/// - "expires in 2:00" is the existing resend cooldown ("Resend code in 30s").
void main() {
  onboardingGoldenTest(
    'tw-on-v0--onboarding-16',
    OnboardingStep.code,
    brightness: Brightness.light,
    filled: true,
  );
}
