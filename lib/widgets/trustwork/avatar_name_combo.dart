import 'package:flutter/material.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';

/// Layouts of Figma `Avatar_Name_combo`.
enum AvatarNameComboLayout {
  /// The component (11:824): name in `heads`, the unknown suffix inline after
  /// it.
  inline,

  /// The chat header frames (405:2555, 375:2598): a [compactAvatarSize]
  /// avatar, name in `nameList`, and an 8px status line ("(Verified)" /
  /// "(unknown)") on its own line.
  compact,
}

/// Figma `Avatar_Name_combo`: an avatar followed by the name.
///
/// When [unknown], the name turns orange and gets a suffix: inline and
/// smaller in [AvatarNameComboLayout.inline] ([unknownSuffix], default
/// `L10n.unknownContactSuffix` "(UNKNOWN)"), or orange on the status line in
/// [AvatarNameComboLayout.compact] (default `L10n.unknownContactListSuffix`
/// "(unknown)"). [verified] puts [verifiedSuffix] (default
/// `L10n.verifiedContactSuffix` "(Verified)") on the compact status line; the
/// inline component has no verified state.
///
/// The name column is [Flexible], so give the combo a bounded width.
class AvatarNameCombo extends StatelessWidget {
  final Widget avatar;
  final String name;
  final AvatarNameComboLayout layout;
  final bool unknown;
  final String? unknownSuffix;
  final bool verified;
  final String? verifiedSuffix;

  /// Optional line under the name (e.g. presence or sync status). In
  /// [AvatarNameComboLayout.compact] it replaces the status suffix and
  /// inherits the neutral [compactStatusStyleFor] style.
  final Widget? subtitle;
  final double gap;

  const AvatarNameCombo({
    required this.avatar,
    required this.name,
    this.layout = AvatarNameComboLayout.inline,
    this.unknown = false,
    this.unknownSuffix,
    this.verified = false,
    this.verifiedSuffix,
    this.subtitle,
    this.gap = 8,
    super.key,
  }) : assert(!(unknown && verified), 'A name is unknown or verified.');

  /// Suffix font size relative to `heads` (Figma PNG: ~11 on 16).
  static const double suffixFontSize = 11;

  /// Compact layout (Figma 405:2555): `Avatar_LIST` Variant3.
  static const double compactAvatarSize = 28;

  /// Compact layout: name box bottom to status line top (405:2559 → 405:2560).
  static const double compactLineGap = 3;

  /// Compact status line: 8px, letter spacing 2% (405:2560).
  static const double compactStatusFontSize = 8;
  static const double compactStatusLetterSpacing = 0.16;

  /// "(Verified)" is the name colour at 50% (405:2560: White, opacity 0.5).
  static const double compactStatusAlpha = 0.5;

  static Color nameColorFor(TrustworkTokens tokens, {required bool unknown}) =>
      unknown ? tokens.orange : tokens.onSurfaceStrong;

  /// The compact status line. No named Figma style is 8px: this is `nameList`
  /// at 8/500 with 2% letter spacing for "(Verified)" and sync status, and
  /// 8/600 in orange for "(unknown)" (375:2602, whose suffix run is SemiBold).
  static TextStyle compactStatusStyleFor(
    TrustworkTokens tokens, {
    required bool unknown,
  }) => tokens.nameList.copyWith(
    fontSize: compactStatusFontSize,
    fontWeight: unknown ? FontWeight.w600 : FontWeight.w500,
    letterSpacing: compactStatusLetterSpacing,
    color: unknown
        ? tokens.orange
        : tokens.onSurfaceStrong.withValues(alpha: compactStatusAlpha),
  );

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final column = switch (layout) {
      AvatarNameComboLayout.inline => _inlineColumn(context, tokens),
      AvatarNameComboLayout.compact => _compactColumn(context, tokens),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        avatar,
        SizedBox(width: gap),
        Flexible(child: column),
      ],
    );
  }

  Widget _inlineColumn(BuildContext context, TrustworkTokens tokens) {
    final style = tokens.heads.copyWith(
      color: nameColorFor(tokens, unknown: unknown),
    );
    final subtitle = this.subtitle;
    return Column(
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
    );
  }

  Widget _compactColumn(BuildContext context, TrustworkTokens tokens) {
    final l10n = L10n.of(context);
    final suffix = unknown
        ? unknownSuffix ?? l10n.unknownContactListSuffix
        : verified
        ? verifiedSuffix ?? l10n.verifiedContactSuffix
        : null;
    final statusLine =
        subtitle ??
        (suffix == null
            ? null
            : Text(
                suffix,
                style: compactStatusStyleFor(tokens, unknown: unknown),
              ));
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: tokens.nameList.copyWith(
            color: nameColorFor(tokens, unknown: unknown),
          ),
        ),
        if (statusLine != null) ...[
          const SizedBox(height: compactLineGap),
          DefaultTextStyle.merge(
            style: compactStatusStyleFor(tokens, unknown: false),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            child: statusLine,
          ),
        ],
      ],
    );
  }
}
