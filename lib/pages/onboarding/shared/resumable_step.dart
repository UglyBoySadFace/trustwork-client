import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import 'package:fluffychat/pages/onboarding/onboarding_flow_coordinator.dart';

/// Wraps a code-entry step that can be resumed after the app is killed.
/// Leaving the step on purpose (back) forgets the pending code so the next
/// start begins at the start of onboarding instead of resurrecting it.
class ResumableStep extends StatelessWidget {
  final Widget child;

  const ResumableStep({super.key, required this.child});

  @override
  Widget build(BuildContext context) => PopScope(
    onPopInvokedWithResult: (didPop, _) {
      if (didPop) OnboardingFlowCoordinator.instance.clearResume();
    },
    child: child,
  );

  /// Back for a step restored after a process kill: nothing is below it on
  /// the stack, so back restarts the flow instead of popping. Null when the
  /// route can pop normally.
  static VoidCallback? restartIfRestored(BuildContext context) =>
      ModalRoute.of(context)?.canPop ?? true
      ? null
      : () {
          OnboardingFlowCoordinator.instance.clearResume();
          context.go('/onboarding/phone');
        };
}
