import 'package:flutter/material.dart';

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/onboarding/phone/view_model/phone_view_model.dart';
import 'package:fluffychat/pages/onboarding/phone/widgets/country_prefix_picker.dart';
import 'package:fluffychat/pages/onboarding/shared/grouped_digits_formatter.dart';
import 'package:fluffychat/pages/onboarding/shared/onboarding_button.dart';
import 'package:fluffychat/widgets/layouts/login_scaffold.dart';
import 'package:fluffychat/widgets/layouts/onboarding_styles.dart';
import 'package:fluffychat/widgets/view_model_builder.dart';

class PhonePage extends StatelessWidget {
  const PhonePage({super.key});

  /// Width of the national-number field next to the prefix box.
  static const double numberFieldWidth = 200;

  /// Dotted placeholder of the empty national number (design `-5`).
  static const String _placeholder = '....................';

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return ViewModelBuilder(
      create: PhoneViewModel.new,
      builder: (context, viewModel, _) {
        final state = viewModel.value;
        return LoginScaffold(
          onboardingHeader: true,
          scrollable: true,
          showBackButton: false,
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                const SizedBox(height: OnboardingStyles.contentTop),
                Text(
                  l10n.onboardingPhoneIntro,
                  style: OnboardingStyles.bodyStrong(context),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 9),
                Text(
                  l10n.onboardingPhoneReassurance,
                  style: OnboardingStyles.bodyStrong(context),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 36),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CountryPrefixPicker(
                      value: state.prefix,
                      onChanged: viewModel.onPrefixChanged,
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: SizedBox(
                        width: numberFieldWidth,
                        child: TextField(
                          controller: viewModel.phoneController,
                          keyboardType: TextInputType.phone,
                          autofillHints: const [
                            AutofillHints.telephoneNumberNational,
                          ],
                          inputFormatters: const [
                            GroupedDigitsFormatter(
                              maxDigits: PhoneViewModel.maxNationalDigits,
                            ),
                          ],
                          style: OnboardingStyles.value(context),
                          cursorColor: OnboardingStyles.foreground(context),
                          decoration: InputDecoration.collapsed(
                            hintText: _placeholder,
                            hintStyle: OnboardingStyles.placeholder(
                              context,
                            ).copyWith(letterSpacing: 3.3),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  l10n.onboardingPhoneHint,
                  style: OnboardingStyles.body(context),
                  textAlign: TextAlign.center,
                ),
                if (state.error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    state.error!,
                    style: OnboardingStyles.error(context),
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: 46),
                OnboardingButton(
                  label: l10n.onboardingNextButton,
                  isLoading: state.isLoading,
                  onPressed: state.isValid && !state.isLoading
                      ? () => viewModel.onContinue(context)
                      : null,
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
  }
}
