import 'package:flutter/material.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';

/// Figma `BASIC_Button`: blue pill (`INFO_CALL`) with a white stroke, a
/// leading icon (question mark by default) and a `Name_contact/chat/phone_list`
/// label. `onPressed == null` renders the disabled grey (`Neutral_light`).
class BasicButton extends StatelessWidget {
  final String label;

  /// Leading icon; defaults to [TwIcons.questionCircle]. Pass
  /// [showIcon] false for a label-only pill.
  final Widget? icon;
  final bool showIcon;
  final VoidCallback? onPressed;

  static const double height = 44.5;

  const BasicButton({
    required this.label,
    this.icon,
    this.showIcon = true,
    this.onPressed,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final enabled = onPressed != null;
    final fill = enabled ? tokens.infoCall : tokens.neutralLight;
    final foreground = tokens.white;
    return Semantics(
      button: true,
      enabled: enabled,
      child: Material(
        color: fill,
        shape: StadiumBorder(
          side: BorderSide(color: tokens.white.withValues(alpha: 0.25)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: height),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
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
                    const SizedBox(width: 12),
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
