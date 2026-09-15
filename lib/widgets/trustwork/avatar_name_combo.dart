import 'package:flutter/material.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';

/// Figma `Avatar_Name_combo`: an avatar followed by the name in `heads`.
/// When [unknown], the name turns orange and gets a smaller suffix
/// ([unknownSuffix], default `L10n.unknownContactSuffix` "(UNKNOWN)").
///
/// The name column is [Flexible], so give the combo a bounded width.
class AvatarNameCombo extends StatelessWidget {
  final Widget avatar;
  final String name;
  final bool unknown;
  final String? unknownSuffix;

  /// Optional line under the name (e.g. presence or sync status).
  final Widget? subtitle;
  final double gap;

  const AvatarNameCombo({
    required this.avatar,
    required this.name,
    this.unknown = false,
    this.unknownSuffix,
    this.subtitle,
    this.gap = 8,
    super.key,
  });

  /// Suffix font size relative to `heads` (Figma PNG: ~11 on 16).
  static const double suffixFontSize = 11;

  static Color nameColorFor(TrustworkTokens tokens, {required bool unknown}) =>
      unknown ? tokens.orange : tokens.onSurfaceStrong;

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final style = tokens.heads.copyWith(
      color: nameColorFor(tokens, unknown: unknown),
    );
    final subtitle = this.subtitle;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        avatar,
        SizedBox(width: gap),
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  text: name,
                  children: [
                    if (unknown)
                      TextSpan(
                        text:
                            ' ${unknownSuffix ?? L10n.of(context).unknownContactSuffix}',
                        style: style.copyWith(fontSize: suffixFontSize),
                      ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: style,
              ),
              ?subtitle,
            ],
          ),
        ),
      ],
    );
  }
}
