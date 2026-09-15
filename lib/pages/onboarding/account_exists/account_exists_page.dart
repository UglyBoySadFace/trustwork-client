import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/onboarding/onboarding_flow_coordinator.dart';
import 'package:fluffychat/pages/onboarding/shared/onboarding_button.dart';
import 'package:fluffychat/widgets/layouts/login_scaffold.dart';
import 'package:fluffychat/widgets/layouts/onboarding_styles.dart';

class AccountExistsPage extends StatelessWidget {
  const AccountExistsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = L10n.of(context);
    final phoneNumber =
        OnboardingFlowCoordinator.instance.phoneNumber ?? '';
    return LoginScaffold(
      onboardingHeader: true,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.person_search_outlined,
                size: 72,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 24),
              Text(
                l10n.onboardingAccountExistsTitle,
                style: OnboardingStyles.title(context),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                l10n.onboardingAccountExistsDescription(phoneNumber),
                textAlign: TextAlign.center,
                style: OnboardingStyles.body(context),
              ),
              const SizedBox(height: 40),
              OnboardingButton(
                label: l10n.onboardingReactivateButton,
                onPressed: () =>
                    context.push('/onboarding/email-reactivate'),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => context.push('/onboarding/email-new'),
                style: OnboardingStyles.textButtonStyle(context),
                child: Text(
                  l10n.onboardingNewAccountButton,
                  style: OnboardingStyles.textAction(context),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
