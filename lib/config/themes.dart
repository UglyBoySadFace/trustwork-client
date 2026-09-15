import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'app_config.dart';

abstract class FluffyThemes {
  static const double columnWidth = 380.0;

  static const double maxTimelineWidth = columnWidth * 2;

  static const double navRailWidth = 80.0;

  static bool isColumnModeByWidth(double width) =>
      width > columnWidth * 2 + navRailWidth;

  static bool isColumnMode(BuildContext context) =>
      isColumnModeByWidth(MediaQuery.sizeOf(context).width);

  static bool isThreeColumnMode(BuildContext context) =>
      MediaQuery.sizeOf(context).width > FluffyThemes.columnWidth * 3.5;

  /// The design background (`BG_Grad_DarkBlue` / `LightApp_BG_Grad`) with
  /// every stop's alpha set to [alpha].
  static LinearGradient backgroundGradient(BuildContext context, int alpha) {
    final theme = Theme.of(context);
    final grad =
        (theme.extension<TrustworkTokens>() ??
                (theme.brightness == Brightness.dark
                    ? TrustworkTokens.dark
                    : TrustworkTokens.light))
            .bgGrad;
    return LinearGradient(
      begin: grad.begin,
      end: grad.end,
      stops: grad.stops,
      colors: grad.colors.map((c) => c.withAlpha(alpha)).toList(),
    );
  }

  static const Duration animationDuration = Duration(milliseconds: 250);
  static const Curve animationCurve = Curves.easeInOut;

  static TrustworkTokens tokensFor(Brightness brightness) =>
      brightness == Brightness.dark
      ? TrustworkTokens.dark
      : TrustworkTokens.light;

  /// Material [ColorScheme] derived from the Figma tokens. The user-chosen
  /// seed colour is intentionally ignored: the design fixes the palette.
  static ColorScheme colorSchemeFor(Brightness brightness) {
    final t = tokensFor(brightness);
    final isDark = brightness == Brightness.dark;
    final surface = t.bgGrad.colors.first;
    Color tint(double opacity, Color base) =>
        Color.alphaBlend(t.motifBlue.withValues(alpha: opacity), base);
    return ColorScheme(
      brightness: brightness,
      primary: t.motifBlue,
      onPrimary: t.white,
      primaryContainer: isDark ? t.motifBlue : t.infoWindow,
      onPrimaryContainer: isDark ? t.white : t.onSurfaceStrong,
      secondary: t.motifBlue,
      onSecondary: t.white,
      secondaryContainer: t.navBarBottom,
      onSecondaryContainer: t.onSurfaceStrong,
      tertiary: t.orange,
      onTertiary: t.white,
      tertiaryContainer: t.orange,
      onTertiaryContainer: t.white,
      error: t.decline,
      onError: t.white,
      errorContainer: t.declineWindowFill,
      onErrorContainer: t.onSurfaceStrong,
      surface: surface,
      onSurface: t.onSurfaceStrong,
      onSurfaceVariant: isDark ? t.neutralLight : t.neutralDark2,
      surfaceContainerLowest: isDark ? surface : t.white,
      surfaceContainerLow: t.navBarBottom,
      surfaceContainer: tint(0.10, t.navBarBottom),
      surfaceContainerHigh: tint(0.18, t.navBarBottom),
      surfaceContainerHighest: tint(0.26, t.navBarBottom),
      outline: isDark ? t.neutralLight : t.neutralDark2,
      outlineVariant: isDark ? t.neutralDark2 : t.neutralLight,
      shadow: t.black,
      scrim: t.black,
      inverseSurface: t.onSurfaceStrong,
      onInverseSurface: surface,
      inversePrimary: isDark ? t.infoWindow : t.navBarBottom,
      surfaceTint: t.motifBlue,
    );
  }

  static TextTheme textThemeFor(TrustworkTokens t) => TextTheme(
    displaySmall: t.txts,
    headlineSmall: t.callerName,
    titleMedium: t.heads,
    bodyMedium: t.nameList,
    labelSmall: t.btnNamesTxt,
  );

  static ThemeData buildTheme(BuildContext context, Brightness brightness) {
    final tokens = tokensFor(brightness);
    final colorScheme = colorSchemeFor(brightness);
    final isColumnMode = FluffyThemes.isColumnMode(context);
    return ThemeData(
      visualDensity: VisualDensity.standard,
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      fontFamily: TrustworkTokens.fontFamily,
      textTheme: textThemeFor(tokens),
      extensions: [tokens],
      dividerColor: brightness == Brightness.dark
          ? colorScheme.surfaceContainerHighest
          : colorScheme.surfaceContainer,
      popupMenuTheme: PopupMenuThemeData(
        color: colorScheme.surfaceContainerLow,
        iconColor: colorScheme.onSurface,
        textStyle: TextStyle(color: colorScheme.onSurface),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConfig.borderRadius / 2),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          iconColor: colorScheme.onSurface,
          disabledIconColor: colorScheme.onSurface,
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(
        selectionColor: colorScheme.onSurface.withAlpha(128),
        selectionHandleColor: colorScheme.secondary,
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppConfig.borderRadius),
        ),
        contentPadding: const EdgeInsets.all(12),
      ),
      chipTheme: ChipThemeData(
        showCheckmark: false,
        backgroundColor: colorScheme.surfaceContainer,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConfig.borderRadius),
        ),
      ),
      appBarTheme: AppBarTheme(
        toolbarHeight: isColumnMode ? 72 : 56,
        shadowColor: isColumnMode
            ? colorScheme.surfaceContainer.withAlpha(128)
            : null,
        surfaceTintColor: isColumnMode ? colorScheme.surface : null,
        backgroundColor: isColumnMode ? colorScheme.surface : null,
        actionsPadding: isColumnMode
            ? const EdgeInsets.symmetric(horizontal: 16.0)
            : null,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: brightness.reversed,
          statusBarBrightness: brightness,
          systemNavigationBarIconBrightness: brightness.reversed,
          systemNavigationBarColor: colorScheme.surface,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          side: BorderSide(width: 1, color: colorScheme.primary),
          shape: RoundedRectangleBorder(
            side: BorderSide(color: colorScheme.primary),
            borderRadius: BorderRadius.circular(AppConfig.borderRadius / 2),
          ),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        strokeCap: StrokeCap.round,
        color: colorScheme.primary,
        refreshBackgroundColor: colorScheme.primaryContainer,
      ),
      snackBarTheme: isColumnMode
          ? const SnackBarThemeData(
              showCloseIcon: true,
              behavior: SnackBarBehavior.floating,
              width: FluffyThemes.columnWidth * 1.5,
            )
          : const SnackBarThemeData(behavior: SnackBarBehavior.floating),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? tokens.motifWhite
              : tokens.neutralDark2,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? tokens.motifBlue
              : tokens.switchOffTrack,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.transparent
              : tokens.neutralDark2,
        ),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStatePropertyAll(tokens.motifBlue),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: tokens.navBarBottom,
        labelTextStyle: WidgetStatePropertyAll(
          tokens.btnNamesTxt.copyWith(color: tokens.onSurfaceStrong),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: tokens.motifBlue,
          foregroundColor: tokens.white,
          shape: const StadiumBorder(),
          textStyle: tokens.nameList,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colorScheme.secondaryContainer,
          foregroundColor: colorScheme.onSecondaryContainer,
          elevation: 0,
          padding: const EdgeInsets.all(16),
          shape: const StadiumBorder(),
          textStyle: tokens.ui16Medium,
        ),
      ),
    );
  }
}

extension on Brightness {
  Brightness get reversed =>
      this == Brightness.dark ? Brightness.light : Brightness.dark;
}

extension BubbleColorTheme on ThemeData {
  Color get bubbleColor => brightness == Brightness.light
      ? colorScheme.primary
      : colorScheme.primaryContainer;

  Color get onBubbleColor => brightness == Brightness.light
      ? colorScheme.onPrimary
      : colorScheme.onPrimaryContainer;

  Color get secondaryBubbleColor => HSLColor.fromColor(
    brightness == Brightness.light
        ? colorScheme.tertiary
        : colorScheme.tertiaryContainer,
  ).withSaturation(0.5).toColor();
}
