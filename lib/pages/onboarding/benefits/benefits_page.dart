import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/widgets/layouts/login_scaffold.dart';
import 'package:fluffychat/widgets/layouts/onboarding_styles.dart';
import 'package:fluffychat/widgets/trustwork/basic_button.dart';

class _Slide {
  final String Function(L10n l10n) title;
  final String Function(L10n l10n) subtitle;
  final IconData icon;

  const _Slide({
    required this.title,
    required this.subtitle,
    required this.icon,
  });
}

final _slides = [
  _Slide(
    title: (l10n) => l10n.onboardingBenefit1Title,
    subtitle: (l10n) => l10n.onboardingBenefit1Subtitle,
    icon: Icons.lock_outline,
  ),
  _Slide(
    title: (l10n) => l10n.onboardingBenefit2Title,
    subtitle: (l10n) => l10n.onboardingBenefit2Subtitle,
    icon: Icons.verified_outlined,
  ),
  _Slide(
    title: (l10n) => l10n.onboardingBenefit3Title,
    subtitle: (l10n) => l10n.onboardingBenefit3Subtitle,
    icon: Icons.handshake_outlined,
  ),
];

class BenefitsPage extends StatefulWidget {
  const BenefitsPage({super.key});

  @override
  State<BenefitsPage> createState() => _BenefitsPageState();
}

class _BenefitsPageState extends State<BenefitsPage> {
  final _controller = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _markSeen() async {
    await AppSettings.hasSeenOnboarding.setItem(true);
    if (!mounted) return;
    context.go('/onboarding/terms');
  }

  void _onContinue() {
    if (_currentPage < _slides.length - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _markSeen();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return LoginScaffold(
      onboardingHeader: true,
      showBackButton: false,
      body: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _controller,
              itemCount: _slides.length,
              onPageChanged: (index) {
                setState(() => _currentPage = index);
              },
              itemBuilder: (context, index) => _SlideView(_slides[index]),
            ),
          ),
          _PageDots(count: _slides.length, current: _currentPage),
          const SizedBox(height: 39),
          SizedBox(
            width: OnboardingStyles.buttonWidth,
            child: BasicButton(
              label: l10n.onboardingNextButton,
              showIcon: false,
              onPressed: _onContinue,
            ),
          ),
          const SizedBox(height: 60),
          TextButton(
            onPressed: _markSeen,
            style: OnboardingStyles.textButtonStyle(context),
            child: Text(
              l10n.onboardingSkipButton,
              style: OnboardingStyles.textAction(context),
            ),
          ),
          const SizedBox(height: 55),
        ],
      ),
    );
  }
}

class _SlideView extends StatelessWidget {
  final _Slide slide;

  const _SlideView(this.slide);

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final tokens = TrustworkTokens.of(context);
    return Column(
      children: [
        const Flexible(flex: 51, child: SizedBox(height: 51)),
        Flexible(
          flex: 200,
          child: SizedBox(
            height: 200,
            child: Center(
              // Placeholder for the design's illustration (not exported).
              child: ShaderMask(
                shaderCallback: tokens.orangeGrad.createShader,
                child: Icon(slide.icon, size: 120, color: tokens.white),
              ),
            ),
          ),
        ),
        const SizedBox(height: 25),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Text(
            slide.title(l10n).toUpperCase(),
            style: OnboardingStyles.title(context),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 20),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 43),
          child: Text(
            slide.subtitle(l10n),
            style: OnboardingStyles.body(context),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}

/// Filled dot for the current slide, hollow rings for the others.
class _PageDots extends StatelessWidget {
  final int count;
  final int current;

  const _PageDots({required this.count, required this.current});

  static const double _size = 12;
  static const double _stroke = 2;

  @override
  Widget build(BuildContext context) {
    final color = OnboardingStyles.foreground(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (index) {
        return Container(
          width: _size,
          height: _size,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: index == current ? color : null,
            border: Border.all(color: color, width: _stroke),
          ),
        );
      }),
    );
  }
}
