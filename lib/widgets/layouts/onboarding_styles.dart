import 'package:flutter/material.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';

/// Text styles and frame metrics shared by the onboarding screens
/// (`design/figma/screens/tw-on-v0--onboarding*.md`, 393x852 frames).
///
/// The onboarding frames use Plus Jakarta Sans at 12/18/20px, which have no
/// named Figma style; they are derived here from the closest token so family,
/// letter spacing and line-height ratio still come from [TrustworkTokens].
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
  static const double _welcomeSize = 18;
  static const double _titleSize = 20;
  static const double _flagSize = 28;

  /// Primary text colour: white on the dark gradient, motif blue on light.
  static Color foreground(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    return Theme.of(context).brightness == Brightness.dark
        ? tokens.onSurfaceStrong
        : tokens.motifBlue;
  }

  static TextStyle welcome(BuildContext context) => TrustworkTokens.of(
    context,
  ).heads.copyWith(fontSize: _welcomeSize, color: foreground(context));

  static TextStyle title(BuildContext context) => TrustworkTokens.of(
    context,
  ).heads.copyWith(fontSize: _titleSize, color: foreground(context));

  static TextStyle bodyStrong(BuildContext context) =>
      _small(context, FontWeight.w700);

  static TextStyle body(BuildContext context) =>
      _small(context, FontWeight.w400);

  static TextStyle link(BuildContext context) => body(context).copyWith(
    color: TrustworkTokens.of(context).motifBlue,
    decoration: TextDecoration.underline,
    decorationColor: TrustworkTokens.of(context).motifBlue,
  );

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
