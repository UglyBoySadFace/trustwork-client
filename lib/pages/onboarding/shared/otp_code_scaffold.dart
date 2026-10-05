import 'package:flutter/material.dart';

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/onboarding/shared/onboarding_button.dart';
import 'package:fluffychat/pages/onboarding/shared/otp_input.dart';
import 'package:fluffychat/pages/onboarding/shared/otp_view_model.dart';
import 'package:fluffychat/pages/onboarding/shared/resumable_step.dart';
import 'package:fluffychat/widgets/layouts/login_scaffold.dart';
import 'package:fluffychat/widgets/layouts/onboarding_styles.dart';

/// Email-code step layout shared by the new-account and reactivation verify
/// pages (`tw-on-v0--onboarding-8/-9/-15/-16`, decision C1 (a): the design's
/// "sent to your phone" becomes the email address, and "expires in 2:00" is
/// the resend cooldown).
class OtpCodeScaffold extends StatelessWidget {
  final OtpViewModel viewModel;
  final String email;

  const OtpCodeScaffold({
    required this.viewModel,
    required this.email,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final state = viewModel.value;
    return LoginScaffold(
      onboardingHeader: true,
      scrollable: true,
      onBack: ResumableStep.restartIfRestored(context),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: [
            const SizedBox(height: OnboardingStyles.contentTop),
            Text(
              l10n.onboardingEmailCodeInstruction(email),
              style: OnboardingStyles.bodyStrong(context),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 76),
            OtpInput(
              onChanged: viewModel.onCodeChanged,
              onCompleted: viewModel.onCodeChanged,
            ),
            const SizedBox(height: 15),
            state.resendCooldown > 0
                ? Text(
                    l10n.onboardingResendCodeIn(state.resendCooldown),
                    style: OnboardingStyles.body(context),
                  )
                : TextButton(
                    onPressed: viewModel.onResend,
                    style: OnboardingStyles.textButtonStyle(context),
                    child: Text(
                      l10n.onboardingResendCode,
                      style: OnboardingStyles.textAction(context),
                    ),
                  ),
            if (state.error != null) ...[
              const SizedBox(height: 8),
              Text(
                state.error!,
                style: OnboardingStyles.error(context),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 61),
            OnboardingButton(
              label: l10n.onboardingVerifyButton,
              isLoading: state.isLoading,
              onPressed: state.code.length == OtpInput.length
                  ? () => viewModel.onVerify(context, state.code)
                  : null,
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
