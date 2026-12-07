import 'package:flutter/material.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';

/// Figma `BASIC_Button` variants.
enum BasicButtonVariant {
  /// Blue pill (`INFO_CALL`) with a 1px outside stroke of `INFO_CALL` under
  /// 30% white, a leading icon and a label.
  filled,

  /// Outlined, icon-only pill (the attach tray, 405:2690): a 1px outside
  /// `INFO_CALL` stroke under a 30% white layer and the icon in the same
  /// colour, at [BasicButton.outlinedWidth] × [BasicButton.outlinedHeight]. The label is only the tooltip and semantics label.
  outlinedIcon,
}

/// Figma `BASIC_Button`: blue pill (`INFO_CALL`) with a light outside stroke, a
/// leading icon (question mark by default) and a `Name_contact/chat/phone_list`
/// label. `onPressed == null` renders the design's disabled pill: fill
/// `Neutral_Dark2` (#636363), stroke and label `Neutral_light` (#ABABAB).
///
/// [BasicButtonVariant.outlinedIcon] draws the outlined, icon-only pill
/// instead; [label] then becomes its tooltip.
class BasicButton extends StatelessWidget {
  final String label;

  /// Leading icon; defaults to [TwIcons.questionCircle]. Pass
  /// [showIcon] false for a label-only pill. An icon without its own colour
  /// or size takes the variant's (white 20px filled, blue 22px outlined).
  final Widget? icon;
  final bool showIcon;
  final VoidCallback? onPressed;
  final BasicButtonVariant variant;

  /// Fill of the enabled [BasicButtonVariant.filled] pill; defaults to
  /// `INFO_CALL`. The pending-request bar passes the `decline/answer` tones
  /// (`tokens.decline`, `tokens.accept`). Disabled pills stay
  /// `Neutral_Dark2`; the outlined variant ignores it.
  final Color? color;

  /// Side padding of the [BasicButtonVariant.filled] pill; it sets the
  /// width of a pill that hugs its content.
  final double horizontalPadding;

  /// Icon → label gap of the [BasicButtonVariant.filled] pill (the
  /// component's 12; some instances tighten it, e.g. 8 or 5).
  final double iconGap;

  static const double height = 44.5;

  /// Figma `BASIC_Button` component padding.
  static const double defaultHorizontalPadding = 24;

  /// Outlined icon-only pill: a 22px icon in a 56×36 pill. Not the Figma
  /// size (66×34 in the four-pill tray, ≈48×27 in the five-pill frame): the
  /// tray is scaled up with the WhatsApp-sized composer above it.
  static const double outlinedHeight = 36;
  static const double outlinedWidth = 56;
  static const double outlinedIconSize = 22;
  static const EdgeInsets outlinedPadding = EdgeInsets.symmetric(
    horizontal: (outlinedWidth - outlinedIconSize) / 2,
    vertical: (outlinedHeight - outlinedIconSize) / 2,
  );

  /// Opacity of the white layer Figma stacks on the `INFO_CALL` stroke and
  /// `info_icon_blue` icon of the outlined pill (visible colour ≈ #768DCC).
  static const double outlinedWhiteLayerAlpha = 0.3;

  const BasicButton({
    required this.label,
    this.icon,
    this.showIcon = true,
    this.onPressed,
    this.variant = BasicButtonVariant.filled,
    this.color,
    this.horizontalPadding = defaultHorizontalPadding,
    this.iconGap = 12,
    super.key,
  });

  /// Stroke and icon colour of the enabled outlined pill. Dark mode composites
  /// the design's 30% white layer over `INFO_CALL`; light mode (no frame)
  /// keeps plain `INFO_CALL`, which reads on the light background.
  static Color outlinedColorFor(
    TrustworkTokens tokens,
    Brightness brightness,
  ) => brightness == Brightness.dark
      ? Color.alphaBlend(
          tokens.white.withValues(alpha: outlinedWhiteLayerAlpha),
          tokens.infoCall,
        )
      : tokens.infoCall;

  /// 1px outside stroke of the [BasicButtonVariant.filled] pill: the fill
  /// under the design's 30% white layer, which on the default `INFO_CALL`
  /// is [outlinedColorFor] in dark (#758DCC) in both brightnesses. A tone
  /// [color] gets its own lighter ring. Disabled pills use `Neutral_light`,
  /// as the design's disabled instances do.
  static Color filledStrokeFor(TrustworkTokens tokens, Color? fill) =>
      fill == null
      ? tokens.neutralLight
      : Color.alphaBlend(
          tokens.white.withValues(alpha: outlinedWhiteLayerAlpha),
          fill,
        );

  @override
  Widget build(BuildContext context) => switch (variant) {
    BasicButtonVariant.filled => _buildFilled(context),
    BasicButtonVariant.outlinedIcon => _buildOutlinedIcon(context),
  };

  Widget _buildOutlinedIcon(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final enabled = onPressed != null;
    final color = enabled
        ? outlinedColorFor(tokens, Theme.of(context).brightness)
        : tokens.neutralLight;
    const shape = StadiumBorder();
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: Material(
          type: MaterialType.transparency,
          // Figma strokes this pill OUTSIDE its box.
          shape: shape.copyWith(
            side: BorderSide(
              color: color,
              strokeAlign: BorderSide.strokeAlignOutside,
            ),
          ),
          // No clip: it would cut the outside stroke. The ink is clipped by
          // the InkWell's [shape].
          child: InkWell(
            onTap: onPressed,
            customBorder: shape,
            child: SizedBox(
              width: outlinedWidth,
              height: outlinedHeight,
              child: Padding(
                padding: outlinedPadding,
                child: IconTheme.merge(
                  data: IconThemeData(color: color, size: outlinedIconSize),
                  child:
                      icon ??
                      TwIcon(
                        TwIcons.questionCircle,
                        color: color,
                        size: outlinedIconSize,
                      ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilled(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final enabled = onPressed != null;
    // Disabled (onboarding NEXT / VERIFY, 303:4820): fill Neutral_Dark2,
    // stroke and label Neutral_light.
    final fill = enabled ? color ?? tokens.infoCall : tokens.neutralDark2;
    final foreground = enabled ? tokens.white : tokens.neutralLight;
    const shape = StadiumBorder();
    return Semantics(
      button: true,
      enabled: enabled,
      child: Material(
        color: fill,
        // Figma strokes this pill OUTSIDE its 185.5×44.5 box.
        shape: shape.copyWith(
          side: BorderSide(
            color: filledStrokeFor(tokens, enabled ? fill : null),
            strokeAlign: BorderSide.strokeAlignOutside,
          ),
        ),
        // No clip: it would cut the outside stroke. The ink is clipped by
        // the InkWell's [shape].
        child: InkWell(
          onTap: onPressed,
          customBorder: shape,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: height),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (showIcon) ...[
                    IconTheme.merge(
                      data: IconThemeData(color: foreground, size: 20),
                      child:
                          icon ??
                          TwIcon(
                            TwIcons.questionCircle,
                            color: foreground,
                            size: 20,
                          ),
                    ),
                    SizedBox(width: iconGap),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: tokens.nameList.copyWith(color: foreground),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
