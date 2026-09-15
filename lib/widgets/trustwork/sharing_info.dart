import 'package:flutter/material.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';

/// Figma `Sharing_info`: a read-only shared value, icon + label stacked over
/// the value (e.g. address / age / country).
class SharingInfo extends StatelessWidget {
  /// Typically [TwIcons.address] or [TwIcons.age].
  final TwIconData icon;
  final String label;
  final String value;

  const SharingInfo({
    required this.icon,
    required this.label,
    required this.value,
    super.key,
  });

  static const double iconSize = 28;
  static const double gap = 10;

  static Color labelColorFor(TrustworkTokens tokens) => tokens.onSurfaceStrong;

  static Color valueColorFor(TrustworkTokens tokens) => tokens.infoIconBlue;

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TwIcon(icon, color: tokens.infoIconBlue, size: iconSize),
        const SizedBox(width: gap),
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: tokens.btnNamesTxt.copyWith(
                  color: labelColorFor(tokens),
                ),
              ),
              Text(
                value,
                style: tokens.btnNamesTxt.copyWith(
                  color: valueColorFor(tokens),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
