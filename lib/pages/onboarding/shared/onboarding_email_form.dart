import 'package:flutter/material.dart';

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/onboarding/shared/onboarding_button.dart';
import 'package:fluffychat/widgets/layouts/login_scaffold.dart';
import 'package:fluffychat/widgets/layouts/onboarding_styles.dart';

/// Email-address entry used by the new-account and reactivation pages.
/// Not in the design: tokens-only restyle with the onboarding scaffold.
class OnboardingEmailForm extends StatelessWidget {
  final String description;
  final TextEditingController controller;
  final String? error;
  final bool isValid;
  final bool isLoading;
  final VoidCallback onContinue;

  const OnboardingEmailForm({
    required this.description,
    required this.controller,
    required this.error,
    required this.isValid,
    required this.isLoading,
    required this.onContinue,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return LoginScaffold(
      onboardingHeader: true,
      scrollable: true,
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            Text(
              l10n.onboardingEmailTitle,
              style: OnboardingStyles.title(context),
            ),
            const SizedBox(height: 8),
            Text(description, style: OnboardingStyles.body(context)),
            const SizedBox(height: 24),
            TextField(
              controller: controller,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                hintText: l10n.onboardingEmailHint,
                prefixIcon: const Icon(Icons.email_outlined),
                border: const OutlineInputBorder(),
                errorText: error,
              ),
            ),
            const SizedBox(height: 24),
            Center(
              child: OnboardingButton(
                label: l10n.onboardingContinueButton,
                isLoading: isLoading,
                onPressed: isValid && !isLoading ? onContinue : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
