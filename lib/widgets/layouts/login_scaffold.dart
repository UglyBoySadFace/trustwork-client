import 'dart:math';

import 'package:flutter/material.dart';

import 'package:particles_network/particles_network.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:url_launcher/url_launcher_string.dart';

import 'package:fluffychat/config/app_config.dart';
import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/platform_infos.dart';
import 'package:fluffychat/widgets/layouts/onboarding_styles.dart';
import 'package:fluffychat/widgets/trustwork/trustwork_logo_and_name.dart';
import 'package:fluffychat/widgets/trustwork/upper_navbar.dart';

class LoginScaffold extends StatelessWidget {
  final Widget body;
  final AppBar? appBar;
  final Widget? bottomNavigationBar;

  /// Onboarding look (`tw-on-v0--onboarding*`): token gradient background,
  /// "Welcome to" + Trustwork logo header above [body], and a floating back
  /// button instead of an app bar.
  final bool onboardingHeader;

  /// With [onboardingHeader]: header and [body] scroll together (forms that
  /// meet the keyboard). Otherwise [body] fills the space below the header.
  final bool scrollable;

  /// With [onboardingHeader]: show the back button when the route can pop.
  final bool showBackButton;

  /// With [onboardingHeader]: what the back button does instead of popping.
  /// When set, the button shows even if the route can't pop.
  final VoidCallback? onBack;

  const LoginScaffold({
    super.key,
    required this.body,
    this.appBar,
    this.bottomNavigationBar,
    this.onboardingHeader = false,
    this.scrollable = false,
    this.showBackButton = true,
    this.onBack,
  });

  Widget _scaffold(BuildContext context) {
    if (!onboardingHeader) {
      return Scaffold(
        key: const Key('LoginScaffold'),
        appBar: appBar,
        body: SafeArea(child: body),
        bottomNavigationBar: bottomNavigationBar,
      );
    }
    final tokens = TrustworkTokens.of(context);
    final canPop =
        showBackButton &&
        (onBack != null || (ModalRoute.of(context)?.canPop ?? false));
    final content = SafeArea(top: false, bottom: false, child: body);
    return DecoratedBox(
      decoration: BoxDecoration(gradient: tokens.bgGrad),
      child: Scaffold(
        key: const Key('LoginScaffold'),
        backgroundColor: Colors.transparent,
        appBar: appBar,
        bottomNavigationBar: bottomNavigationBar,
        body: Stack(
          children: [
            Positioned.fill(
              child: scrollable
                  ? SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [const OnboardingHeader(), content],
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const OnboardingHeader(),
                        Expanded(child: content),
                      ],
                    ),
            ),
            if (canPop)
              SafeArea(
                child: Align(
                  alignment: Alignment.topLeft,
                  child: IconTheme.merge(
                    data: IconThemeData(
                      color: OnboardingStyles.foreground(context),
                    ),
                    child: UpperNavBarBackButton(onPressed: onBack),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = TrustworkTokens.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobileMode = !FluffyThemes.isColumnModeByWidth(
          constraints.maxWidth,
        );
        if (isMobileMode) {
          return _scaffold(context);
        }
        return Container(
          decoration: BoxDecoration(gradient: tokens.bgGrad),
          child: Stack(
            children: [
              if (!MediaQuery.disableAnimationsOf(context))
                ParticleNetwork(
                  maxSpeed: 0.25,
                  particleColor: theme.colorScheme.primary,
                  lineColor: theme.colorScheme.secondary,
                ),
              Column(
                children: [
                  const SizedBox(height: 16),
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: Material(
                          borderRadius: BorderRadius.circular(
                            AppConfig.borderRadius,
                          ),
                          clipBehavior: Clip.hardEdge,
                          elevation:
                              theme.appBarTheme.scrolledUnderElevation ?? 4,
                          shadowColor: theme.appBarTheme.shadowColor,
                          child: ConstrainedBox(
                            constraints: isMobileMode
                                ? const BoxConstraints()
                                : const BoxConstraints(
                                    maxWidth: 480,
                                    maxHeight: 640,
                                  ),
                            child: _scaffold(context),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const _PrivacyButtons(mainAxisAlignment: .center),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// "Welcome to" + `TrustworkLogoAndName`, placed like the onboarding frames
/// (text top at 113px of an 852px frame, or below the status bar if taller).
class OnboardingHeader extends StatelessWidget {
  const OnboardingHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final top = max(
      MediaQuery.paddingOf(context).top + 16,
      OnboardingStyles.headerTop,
    );
    return Padding(
      padding: EdgeInsets.only(top: top),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            L10n.of(context).onboardingWelcomeTo,
            style: OnboardingStyles.welcome(context),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: OnboardingStyles.headerGap),
          const TrustworkLogoAndName(scale: OnboardingStyles.logoScale),
        ],
      ),
    );
  }
}

class _PrivacyButtons extends StatelessWidget {
  final MainAxisAlignment mainAxisAlignment;
  const _PrivacyButtons({required this.mainAxisAlignment});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shadowTextStyle = TextStyle(color: theme.colorScheme.secondary);
    return SizedBox(
      height: 64,
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Row(
          mainAxisAlignment: mainAxisAlignment,
          children: [
            TextButton(
              onPressed: () => launchUrlString(AppConfig.website),
              child: Text(L10n.of(context).website, style: shadowTextStyle),
            ),
            TextButton(
              onPressed: () => launchUrlString(AppConfig.supportUrl),
              child: Text(L10n.of(context).help, style: shadowTextStyle),
            ),
            TextButton(
              onPressed: () => launchUrl(AppConfig.privacyUrl),
              child: Text(L10n.of(context).privacy, style: shadowTextStyle),
            ),
            TextButton(
              onPressed: () => PlatformInfos.showDialog(context),
              child: Text(L10n.of(context).about, style: shadowTextStyle),
            ),
          ],
        ),
      ),
    );
  }
}
