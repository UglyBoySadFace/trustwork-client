import 'package:flutter/material.dart';

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/onboarding/shared/onboarding_button.dart';
import 'package:fluffychat/pages/onboarding/welcome/view_model/welcome_view_model.dart';
import 'package:fluffychat/widgets/layouts/login_scaffold.dart';
import 'package:fluffychat/widgets/layouts/onboarding_styles.dart';
import 'package:fluffychat/widgets/view_model_builder.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = L10n.of(context);
    return ViewModelBuilder(
      create: WelcomeViewModel.new,
      builder: (context, viewModel, _) {
        final state = viewModel.value;
        return LoginScaffold(
          onboardingHeader: true,
          showBackButton: false,
          body: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.verified_user_outlined,
                    size: 80,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    l10n.onboardingWelcomeTitle,
                    style: OnboardingStyles.title(context),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.onboardingWelcomeDescription,
                    style: OnboardingStyles.body(context),
                    textAlign: TextAlign.center,
                  ),
                  if (state.error != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      state.error!,
                      style: OnboardingStyles.error(context),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  const SizedBox(height: 40),
                  OnboardingButton(
                    label: l10n.onboardingWelcomeButton,
                    isLoading: state.isLoading,
                    onPressed: () => viewModel.onContinue(context),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
