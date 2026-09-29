import 'package:flutter/material.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';

/// Figma `arrows` (set 375:2370, `Property 1 = 1|2|3`): the benefit-carousel
/// page indicator. Past pages are filled dots, the current page is a brush
/// arrow and future pages are rings.
class Arrows extends StatelessWidget {
  /// 0-based index of the current page (`Property 1` minus one).
  final int current;
  final int count;

  /// Defaults to [defaultColor].
  final Color? color;

  const Arrows({required this.current, this.count = 3, this.color, super.key})
    : assert(count > 0),
      assert(current >= 0 && current < count);

  /// Brush arrow box (`Group 6`, 12x12).
  static const double arrowSize = 12;

  /// Dot diameter; the stroke is centred on it, as in Figma.
  static const double dotSize = 11;

  /// Figma strokes the dots with the "Grindhouse" brush at weight 2 and a
  /// variable width of 0.1875-0.5, so the visible line is about 0.4-1px. A
  /// uniform 1px stroke stands in for it.
  static const double dotStroke = 1;

  /// Auto-layout item spacing.
  static const double gap = 6;

  /// Dark: `INFO_CALL` under 30% white (about #768DCC). Light: `INFO_CALL`.
  static Color defaultColor(TrustworkTokens tokens, Brightness brightness) =>
      brightness == Brightness.dark
      ? Color.alphaBlend(tokens.white.withValues(alpha: 0.3), tokens.infoCall)
      : tokens.infoCall;

  @override
  Widget build(BuildContext context) {
    final effectiveColor =
        color ??
        defaultColor(TrustworkTokens.of(context), Theme.of(context).brightness);
    return SizedBox(
      height: arrowSize,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        // Figma counter-axis alignment MAX: the 11px dots sit on the bottom.
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: gap,
        children: [
          for (var i = 0; i < count; i++)
            if (i == current)
              TwIcon(
                TwIcons.brushArrow,
                size: arrowSize,
                color: effectiveColor,
              )
            else
              _Dot(color: effectiveColor, filled: i < current),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  final Color color;
  final bool filled;

  const _Dot({required this.color, required this.filled});

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: filled ? color : null,
      border: Border.all(
        color: color,
        width: Arrows.dotStroke,
        strokeAlign: BorderSide.strokeAlignCenter,
      ),
    ),
    child: const SizedBox.square(dimension: Arrows.dotSize),
  );
}
