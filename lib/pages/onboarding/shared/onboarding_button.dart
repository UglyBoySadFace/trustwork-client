import 'package:flutter/material.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/widgets/layouts/onboarding_styles.dart';
import 'package:fluffychat/widgets/trustwork/basic_button.dart';

/// Onboarding pill: a label-only [BasicButton] at the design width that shows
/// a spinner (and is disabled) while [isLoading].
class OnboardingButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;

  const OnboardingButton({
    required this.label,
    this.onPressed,
    this.isLoading = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: OnboardingStyles.buttonWidth,
      child: BasicButton(
        label: label,
        showIcon: isLoading,
        icon: SizedBox.square(
          dimension: 16,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: TrustworkTokens.of(context).white,
          ),
        ),
        onPressed: isLoading ? null : onPressed,
      ),
    );
  }
}
