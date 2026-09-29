import 'package:flutter/material.dart';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/widgets/layouts/login_scaffold.dart';
import 'package:fluffychat/widgets/layouts/onboarding_styles.dart';
import 'package:fluffychat/widgets/trustwork/arrows.dart';
import 'package:fluffychat/widgets/trustwork/basic_button.dart';

class _Slide {
  final String Function(L10n l10n) title;

  /// Body as prefix / bold span / suffix.
  final (String, String, String) Function(L10n l10n) subtitle;

  /// SVG in `assets/illustrations/` (opacity 0.8 is baked in).
  final String illustration;

  /// Horizontal offset of the art from the centre of the frame.
  final double illustrationOffset;

  const _Slide({
    required this.title,
    required this.subtitle,
    required this.illustration,
    this.illustrationOffset = 0,
  });
}

final _slides = [
  _Slide(
    title: (l10n) => l10n.onboardingBenefit1Title,
    subtitle: (l10n) => (
      l10n.onboardingBenefit1SubtitlePrefix,
      l10n.onboardingBenefit1SubtitleStrong,
      l10n.onboardingBenefit1SubtitleSuffix,
    ),
    illustration: 'assets/illustrations/benefit_1.svg',
  ),
  _Slide(
    title: (l10n) => l10n.onboardingBenefit2Title,
    subtitle: (l10n) => (
      l10n.onboardingBenefit2SubtitlePrefix,
      l10n.onboardingBenefit2SubtitleStrong,
      l10n.onboardingBenefit2SubtitleSuffix,
    ),
    illustration: 'assets/illustrations/benefit_2.svg',
  ),
  _Slide(
    title: (l10n) => l10n.onboardingBenefit3Title,
    subtitle: (l10n) => (
      l10n.onboardingBenefit3SubtitlePrefix,
      l10n.onboardingBenefit3SubtitleStrong,
      l10n.onboardingBenefit3SubtitleSuffix,
    ),
    illustration: 'assets/illustrations/benefit_3.svg',
    // Frame x=165, w=94: 15.5px right of the 393px frame's centre.
    illustrationOffset: 15.5,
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
          Arrows(count: _slides.length, current: _currentPage),
          const SizedBox(height: 24),
          SizedBox(
            width: OnboardingStyles.buttonWidth,
            child: BasicButton(
              label: l10n.onboardingNextButton,
              showIcon: false,
              onPressed: _onContinue,
            ),
          ),
          const SizedBox(height: 37),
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
    final (prefix, strong, suffix) = slide.subtitle(l10n);
    return Column(
      children: [
        // Illustration box top at y=251 of the frame.
        const Flexible(flex: 52, child: SizedBox(height: 52)),
        Flexible(
          flex: 200,
          child: SizedBox(
            height: 200,
            child: Center(
              child: Transform.translate(
                offset: Offset(slide.illustrationOffset, 0),
                child: SvgPicture.asset(slide.illustration, height: 200),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 56),
          child: Text(
            slide.title(l10n),
            style: OnboardingStyles.benefitTitle(context),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 21),
        Padding(
          // Design box is x=38, w=317. The bundle has no Plus Jakarta Sans
          // Regular, so the 400 body renders in Medium, which is about 1%
          // wider; 2px more a side keeps the design's line breaks.
          padding: const EdgeInsets.symmetric(horizontal: 36),
          child: Text.rich(
            TextSpan(
              style: OnboardingStyles.benefitBody(context),
              children: [
                TextSpan(text: prefix),
                TextSpan(
                  text: strong,
                  style: OnboardingStyles.benefitBodyStrong(context),
                ),
                TextSpan(text: suffix),
              ],
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}
