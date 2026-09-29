import 'package:flutter/material.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';

/// Text styles and frame metrics shared by the onboarding screens
/// (`design/figma/screens/tw-on-v0--onboarding*.md`, 393x852 frames).
///
/// The onboarding frames use Plus Jakarta Sans at 12/18/20px, which have no
/// named Figma style; they are derived here from the closest token so family
/// and line-height ratio still come from [TrustworkTokens]. Letter spacing is
/// the frames' own (px, as in Figma).
abstract final class OnboardingStyles {
  /// Width of the NEXT / VERIFY / LET'S SIGN UP pill.
  static const double buttonWidth = 187;

  /// Distance from the frame top to the "Welcome to" line.
  static const double headerTop = 113;

  /// Gap between "Welcome to" and the logo.
  static const double headerGap = 20;

  /// `TRUSTWORK` wordmark is Inter 22.76px; the token is 16px.
  static const double logoScale = 22.75562858581543 / 16;

  /// Gap between the header and the first line of page content.
  static const double contentTop = 34;

  static const double _smallSize = 12;
  static const double _smallLineHeight = 15;
  static const double _smallLetterSpacing = 0.6;
  static const double _benefitBodyLineHeight = 15.12;
  static const double _welcomeSize = 18;
  static const double _welcomeLetterSpacing = 0.9;
  static const double _titleSize = 20;
  static const double _titleLetterSpacing = 1;
  static const double _flagSize = 28;

  /// Share of white laid over a blue in the frames' "30% white" fills
  /// (light benefit body, T&C link, dark `arrows`).
  static const double _whiteOverlay = 0.3;

  /// Primary text colour: white on the dark gradient, motif blue on light.
  static Color foreground(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    return Theme.of(context).brightness == Brightness.dark
        ? tokens.onSurfaceStrong
        : tokens.motifBlue;
  }

  /// [base] under a 30% white fill, as the frames stack them.
  static Color _softened(TrustworkTokens tokens, Color base) =>
      Color.alphaBlend(tokens.white.withValues(alpha: _whiteOverlay), base);

  static TextStyle welcome(BuildContext context) =>
      TrustworkTokens.of(context).heads.copyWith(
        fontSize: _welcomeSize,
        letterSpacing: _welcomeLetterSpacing,
        color: foreground(context),
      );

  static TextStyle title(BuildContext context) =>
      TrustworkTokens.of(context).heads.copyWith(
        fontSize: _titleSize,
        letterSpacing: _titleLetterSpacing,
        color: foreground(context),
      );

  /// Benefit slide title: `Caller/Calle_name` (24/700), mixed case.
  static TextStyle benefitTitle(BuildContext context) => TrustworkTokens.of(
    context,
  ).callerName.copyWith(color: foreground(context));

  /// Benefit slide body. Dark: `LIGHT mode/Light:infoBG`; light: `INFO_CALL`
  /// under 30% white.
  static TextStyle benefitBody(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    return body(context).copyWith(
      height: _benefitBodyLineHeight / _smallSize,
      color: Theme.of(context).brightness == Brightness.dark
          ? TrustworkPalette.lightInfoBg
          : _softened(tokens, tokens.infoCall),
    );
  }

  /// The bold span inside [benefitBody].
  static TextStyle benefitBodyStrong(BuildContext context) =>
      benefitBody(context).copyWith(fontWeight: FontWeight.w700);

  static TextStyle bodyStrong(BuildContext context) =>
      _small(context, FontWeight.w700);

  static TextStyle body(BuildContext context) =>
      _small(context, FontWeight.w400);

  /// T&C link: motif blue under 30% white.
  static TextStyle link(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final color = _softened(tokens, tokens.motifBlue);
    return body(context).copyWith(
      color: color,
      decoration: TextDecoration.underline,
      decorationColor: color,
    );
  }

  static TextStyle textAction(BuildContext context) =>
      body(context).copyWith(color: TrustworkTokens.of(context).motifBlue);

  static TextStyle error(BuildContext context) =>
      body(context).copyWith(color: Theme.of(context).colorScheme.error);

  /// Big entry value: `+420`, `776 836 170`, `123 987`.
  static TextStyle value(BuildContext context) => TrustworkTokens.of(
    context,
  ).callerName.copyWith(color: foreground(context));

  static TextStyle placeholder(BuildContext context) => TrustworkTokens.of(
    context,
  ).callerName.copyWith(color: TrustworkTokens.of(context).neutralDark2);

  static TextStyle flag(BuildContext context) =>
      const TextStyle(fontSize: _flagSize, height: 1);

  static TextStyle _small(BuildContext context, FontWeight weight) =>
      TrustworkTokens.of(context).nameList.copyWith(
        fontSize: _smallSize,
        height: _smallLineHeight / _smallSize,
        letterSpacing: _smallLetterSpacing,
        fontWeight: weight,
        color: foreground(context),
      );

  static ButtonStyle textButtonStyle(BuildContext context) =>
      TextButton.styleFrom(
        foregroundColor: TrustworkTokens.of(context).motifBlue,
        minimumSize: const Size(64, 40),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      );
}
