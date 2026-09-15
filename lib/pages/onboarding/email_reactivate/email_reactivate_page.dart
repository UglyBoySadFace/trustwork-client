import 'package:flutter/material.dart';

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/onboarding/email_reactivate/view_model/email_reactivate_view_model.dart';
import 'package:fluffychat/pages/onboarding/shared/onboarding_email_form.dart';
import 'package:fluffychat/widgets/view_model_builder.dart';

class EmailReactivatePage extends StatelessWidget {
  const EmailReactivatePage({super.key});

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder(
      create: EmailReactivateViewModel.new,
      builder: (context, viewModel, _) {
        final state = viewModel.value;
        return OnboardingEmailForm(
          description: L10n.of(context).onboardingReactivateEmailDescription,
          controller: viewModel.emailController,
          error: state.error,
          isValid: state.isValid,
          isLoading: state.isLoading,
          onContinue: () => viewModel.onContinue(context),
        );
      },
    );
  }
}
