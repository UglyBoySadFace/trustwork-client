import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/pages/onboarding/benefits/benefits_page.dart';
import 'package:fluffychat/pages/onboarding/email_new_verify/email_new_verify_page.dart';
import 'package:fluffychat/pages/onboarding/onboarding_flow_coordinator.dart';
import 'package:fluffychat/pages/onboarding/phone/phone_page.dart';
import 'package:fluffychat/pages/onboarding/terms/terms_page.dart';
import 'golden_harness.dart';

/// Shared driver for the `tw-on-v0--onboarding*` goldens.
///
/// Differences expected in every onboarding golden (don't flag in verify):
/// - no iOS status bar, home indicator or system keyboard (the design PNGs
///   draw them; the app uses the platform keyboard);
/// - no `TOP_darkening` band behind the status bar;
/// - the header shield is the hand-authored `TwIcons.trustworkShield`: a
///   little larger and with a heavier outline than the design's;
/// - Plus Jakarta Sans Regular (400) isn't bundled, so 12px copy renders in
///   Medium, slightly bolder and wider than the design.
///
/// Benefit slides (`onboarding`, `-2`, `-3`, `-6`, `-10`, `-11`) also:
/// - the body box is 321px wide instead of 317px, so the Medium stand-in
///   keeps the design's line breaks;
/// - the `arrows` rings use a uniform 1px stroke; Figma draws them with a
///   variable-width brush.
enum OnboardingStep { benefit1, benefit2, benefit3, terms, phone, code }

const onboardingFrame = Size(393, 852);

/// Example data from the design PNGs.
const onboardingSampleNationalNumber = '776836170';
const onboardingSampleCode = '123987';
const onboardingSampleEmail = 'jan.novak@example.com';

Future<void> _enterAndUnfocus(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
}

Future<void> pumpOnboardingStep(
  WidgetTester tester,
  OnboardingStep step, {
  required Brightness brightness,
  bool filled = false,
}) async {
  switch (step) {
    case OnboardingStep.benefit1:
    case OnboardingStep.benefit2:
    case OnboardingStep.benefit3:
      await pumpDesignFrame(
        tester,
        const BenefitsPage(),
        frame: onboardingFrame,
        brightness: brightness,
      );
      for (var i = 0; i < step.index; i++) {
        await tester.tap(find.text('NEXT'));
        await tester.pumpAndSettle();
      }
    case OnboardingStep.terms:
      await pumpDesignFrame(
        tester,
        const TermsPage(),
        frame: onboardingFrame,
        brightness: brightness,
      );
    case OnboardingStep.phone:
      await pumpDesignFrame(
        tester,
        const PhonePage(),
        frame: onboardingFrame,
        brightness: brightness,
      );
      if (filled) {
        await _enterAndUnfocus(tester, onboardingSampleNationalNumber);
      }
    case OnboardingStep.code:
      OnboardingFlowCoordinator.instance.newEmail = onboardingSampleEmail;
      addTearDown(() => OnboardingFlowCoordinator.instance.newEmail = null);
      await pumpDesignFrame(
        tester,
        const EmailNewVerifyPage(),
        frame: onboardingFrame,
        brightness: brightness,
      );
      if (filled) await _enterAndUnfocus(tester, onboardingSampleCode);
  }
}

void onboardingGoldenTest(
  String slug,
  OnboardingStep step, {
  required Brightness brightness,
  bool filled = false,
}) {
  testWidgets(slug, (tester) async {
    await pumpOnboardingStep(
      tester,
      step,
      brightness: brightness,
      filled: filled,
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$slug.png'),
    );
  });
}
