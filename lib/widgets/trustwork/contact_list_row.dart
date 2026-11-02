import 'package:flutter/material.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/chat_list/unread_bubble.dart';
import 'package:fluffychat/widgets/trustwork/avatar_name_combo.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';

/// What sits at the right edge of a [ContactListRow].
enum ContactListTrailing { date, call, none }

/// Figma `CONTACT_list`: avatar, name, a preview of up to two lines, and a
/// trailing date + unread pill (or a call glyph). Ends in a divider.
///
/// When [unknown] (a pending incoming contact request, decision C3 (a)) the
/// name turns orange with a small suffix, the pill turns orange and the
/// divider turns orange. Pass the avatar with `AvatarIdentity.unknown`
/// (and `AvatarUnknownStyle.ringed` to match the list design) yourself.
class ContactListRow extends StatelessWidget {
  final Widget avatar;
  final String name;

  /// Plain preview text, styled by the row.
  final String? preview;

  /// Custom preview (typing indicator, async body...). Replaces [preview] and
  /// inherits the row's preview text style.
  final Widget? previewOverride;
  final int previewMaxLines;
  final String? dateLabel;

  /// Count for the default pill ([UnreadBubble.count]); 0 hides it.
  final int unreadCount;

  /// Replaces the default pill (e.g. a room-bound [UnreadBubble]).
  final Widget? unreadBadge;
  final bool unknown;

  /// Defaults to `L10n.unknownContactListSuffix` "(unknown)".
  final String? unknownSuffix;
  final ContactListTrailing trailing;

  /// Replaces the date / call trailing (plan 09 injects a call switch).
  final Widget? trailingOverride;

  /// Extra action at the far right (e.g. decline-invite button).
  final Widget? trailingAction;

  /// Small icons after the name (muted, pinned...).
  final List<Widget> statusIcons;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool selected;
  final bool showDivider;

  const ContactListRow({
    required this.avatar,
    required this.name,
    this.preview,
    this.previewOverride,
    this.previewMaxLines = 2,
    this.dateLabel,
    this.unreadCount = 0,
    this.unreadBadge,
    this.unknown = false,
    this.unknownSuffix,
    this.trailing = ContactListTrailing.date,
    this.trailingOverride,
    this.trailingAction,
    this.statusIcons = const [],
    this.onTap,
    this.onLongPress,
    this.selected = false,
    this.showDivider = true,
    super.key,
  });

  /// Row metrics. Figma's CONTACT_list is smaller (11/9px text); Debugging
  /// 02 asked for WhatsApp/Signal sized rows.
  static const double minHeight = 76;
  static const EdgeInsets padding = EdgeInsets.fromLTRB(16, 10, 12, 10);
  static const double avatarGap = 14;
  static const double nameFontSize = 16.5;
  static const double previewFontSize = 14;
  static const double dateFontSize = 12;
  static const double trailingGap = 12;
  static const double callIconSize = 24;
  static const double dividerAlpha = 0.3;
  static const double unknownDividerAlpha = 0.5;

  static Color nameColorFor(TrustworkTokens tokens, {required bool unknown}) =>
      AvatarNameCombo.nameColorFor(tokens, unknown: unknown);

  static Color secondaryColorFor(TrustworkTokens tokens) => tokens.neutralLight;

  static Color dividerColorFor(
    TrustworkTokens tokens, {
    required bool unknown,
  }) => unknown
      ? tokens.orange.withValues(alpha: unknownDividerAlpha)
      : tokens.motifBlue.withValues(alpha: dividerAlpha);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = TrustworkTokens.of(context);
    final nameStyle = tokens.nameList.copyWith(
      color: nameColorFor(tokens, unknown: unknown),
      fontSize: nameFontSize,
      height: 1.25,
      letterSpacing: 0,
    );
    final secondaryStyle = tokens.btnNamesTxt.copyWith(
      color: secondaryColorFor(tokens),
      fontSize: previewFontSize,
      height: 1.3,
      letterSpacing: 0,
    );

    final badge =
        unreadBadge ??
        (unreadCount > 0
            ? UnreadBubble.count(unreadCount, orange: unknown)
            : null);
    final date =
        trailingOverride == null && trailing == ContactListTrailing.date
        ? dateLabel
        : null;
    final side =
        trailingOverride ??
        (trailing == ContactListTrailing.call
            ? TwIcon(TwIcons.call, color: tokens.motifBlue, size: callIconSize)
            : null);
    final previewWidget =
        previewOverride ?? (preview == null ? null : Text(preview!));
    final trailingAction = this.trailingAction;

    final textColumn = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text.rich(
                TextSpan(
                  text: name,
                  children: [
                    if (unknown)
                      TextSpan(
                        text:
                            ' ${unknownSuffix ?? L10n.of(context).unknownContactListSuffix}',
                        style: nameStyle.copyWith(fontSize: dateFontSize),
                      ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                softWrap: false,
                style: nameStyle,
              ),
            ),
            for (final icon in statusIcons)
              Padding(padding: const EdgeInsets.only(left: 4), child: icon),
          ],
        ),
        if (previewWidget != null) ...[
          const SizedBox(height: 2),
          DefaultTextStyle.merge(
            style: secondaryStyle,
            maxLines: previewMaxLines,
            overflow: TextOverflow.ellipsis,
            child: previewWidget,
          ),
        ],
      ],
    );

    return Material(
      color: selected
          ? theme.colorScheme.secondaryContainer
          : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Container(
          constraints: const BoxConstraints(minHeight: minHeight),
          padding: padding,
          decoration: showDivider
              ? BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: dividerColorFor(tokens, unknown: unknown),
                    ),
                  ),
                )
              : null,
          child: Row(
            children: [
              avatar,
              const SizedBox(width: avatarGap),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: textColumn),
                    if (date != null || badge != null) ...[
                      const SizedBox(width: trailingGap),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (date != null)
                            Text(
                              date,
                              maxLines: 1,
                              style: secondaryStyle.copyWith(
                                fontSize: dateFontSize,
                              ),
                            ),
                          if (date != null && badge != null)
                            const SizedBox(height: 4),
                          ?badge,
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (side != null) ...[const SizedBox(width: trailingGap), side],
              if (trailingAction != null) ...[
                const SizedBox(width: 4),
                trailingAction,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
