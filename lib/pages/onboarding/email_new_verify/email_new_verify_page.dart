import 'package:flutter/material.dart';

import 'package:fluffychat/pages/onboarding/email_new_verify/view_model/email_new_verify_view_model.dart';
import 'package:fluffychat/pages/onboarding/onboarding_flow_coordinator.dart';
import 'package:fluffychat/pages/onboarding/shared/otp_code_scaffold.dart';
import 'package:fluffychat/widgets/view_model_builder.dart';

class EmailNewVerifyPage extends StatelessWidget {
  const EmailNewVerifyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final email = OnboardingFlowCoordinator.instance.newEmail ?? '';
    return ViewModelBuilder(
      create: EmailNewVerifyViewModel.new,
      builder: (context, viewModel, _) =>
          OtpCodeScaffold(viewModel: viewModel, email: email),
    );
  }
}
