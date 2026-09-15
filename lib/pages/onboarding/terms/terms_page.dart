import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher_string.dart';

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/widgets/layouts/login_scaffold.dart';
import 'package:fluffychat/widgets/layouts/onboarding_styles.dart';
import 'package:fluffychat/widgets/trustwork/basic_button.dart';

class TermsPage extends StatelessWidget {
  const TermsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final link = OnboardingStyles.link(context);
    return LoginScaffold(
      onboardingHeader: true,
      showBackButton: false,
      body: Column(
        children: [
          const SizedBox(height: 38),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 72),
            child: Text(
              l10n.onboardingTermsHeadline,
              style: OnboardingStyles.title(context),
              textAlign: TextAlign.center,
            ),
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text.rich(
              TextSpan(
                style: OnboardingStyles.body(context),
                children: [
                  TextSpan(text: l10n.onboardingTermsPrefix),
                  TextSpan(
                    text: l10n.onboardingTermsLink,
                    style: link,
                    recognizer: TapGestureRecognizer()
                      ..onTap = () => launchUrlString(
                        'https://trustwork.example.com/terms',
                      ),
                  ),
                  TextSpan(text: l10n.onboardingTermsAnd),
                  TextSpan(
                    text: l10n.onboardingPrivacyLink,
                    style: link,
                    recognizer: TapGestureRecognizer()
                      ..onTap = () => launchUrlString(
                        'https://trustwork.example.com/privacy',
                      ),
                  ),
                  TextSpan(text: l10n.onboardingTermsSuffix),
                ],
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 86),
          SizedBox(
            width: OnboardingStyles.buttonWidth,
            child: BasicButton(
              label: l10n.onboardingSignUpButton,
              showIcon: false,
              onPressed: () => context.go('/onboarding/phone'),
            ),
          ),
          const SizedBox(height: 155),
        ],
      ),
    );
  }
}
