import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:matrix/matrix.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/trustwork_identity.dart';
import 'package:fluffychat/widgets/avatar.dart';

enum ContactSettingsVariant { full, collapsed }

/// Figma `CONTACT_settings`: the profile header. [ContactSettingsVariant.full]
/// is the Dark-6 layout (name, status, big avatar with TW badge, Trustwork ID,
/// country); [ContactSettingsVariant.collapsed] keeps only avatar, badge and
/// flag (used when the page is scrolled).
class ContactSettings extends StatelessWidget {
  final ContactSettingsVariant variant;
  final String mxid;
  final String name;
  final String? status;
  final Uri? avatarUrl;
  final Client? client;
  final VoidCallback? onAvatarTap;

  /// Defaults to [isTrustworkUser] of [mxid].
  final bool? trustworkBadge;

  /// Full variant only: actions left and right of the avatar (contact page:
  /// Message bubble and Call button).
  final Widget? leadingAction;
  final Widget? trailingAction;

  /// Full variant only: centred on the ID underline (the contact page's
  /// more / less chip).
  final Widget? underlineChip;

  /// Full variant only: the ID line's text for the formatted number.
  /// Defaults to "TRUSTWORK ID: …"; the business member page says
  /// "Phone: …".
  final String Function(String formattedId)? idLabel;

  const ContactSettings({
    required this.mxid,
    required this.name,
    this.variant = ContactSettingsVariant.full,
    this.status,
    this.avatarUrl,
    this.client,
    this.onAvatarTap,
    this.trustworkBadge,
    this.leadingAction,
    this.trailingAction,
    this.underlineChip,
    this.idLabel,
    super.key,
  });

  /// Dark-6 avatar diameter (the instance is larger than `AvatarSize.big`).
  static const double fullAvatarSize = 125;

  /// Width of the ID + country block and its underline (Dark-6).
  static const double idBlockWidth = 281;
  static const double collapsedHeight = 62;

  /// Height of [underlineChip]; it is centred on the ID underline.
  static const double underlineChipHeight = 16;

  // TODO(design-B3): the country is a Czech placeholder until `GET /me`
  // returns it.
  static const String countryFlag = '🇨🇿';

  static Color idColorFor(TrustworkTokens tokens) => tokens.neutralLight;

  static Color underlineColorFor(TrustworkTokens tokens) => tokens.infoCall;

  static Future<void> copyId(BuildContext context, String mxid) async {
    await Clipboard.setData(ClipboardData(text: mxid));
    if (!context.mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(L10n.of(context).copiedToClipboard)),
    );
  }

  bool get _badge => trustworkBadge ?? isTrustworkUser(mxid);

  @override
  Widget build(BuildContext context) => switch (variant) {
    ContactSettingsVariant.full => _full(context),
    ContactSettingsVariant.collapsed => _collapsed(context),
  };

  Widget _country(TrustworkTokens tokens, L10n l10n, {bool label = true}) =>
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(countryFlag, style: tokens.nameList.copyWith(fontSize: 13)),
          if (label) ...[
            const SizedBox(width: 6),
            Text(
              l10n.countryPlaceholderCzechRepublic.toUpperCase(),
              style: tokens.btnNamesTxt.copyWith(
                color: idColorFor(tokens),
                fontWeight: FontWeight.w600,
                letterSpacing: 0.9,
              ),
            ),
          ],
        ],
      );

  Widget _full(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final l10n = L10n.of(context);
    final status = this.status;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          name,
          key: const Key('ContactSettingsName'),
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: tokens.callerName.copyWith(color: tokens.onSurfaceStrong),
        ),
        if (status != null && status.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            status,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: tokens.btnNamesTxt.copyWith(color: tokens.neutralLight),
          ),
        ],
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(child: Center(child: leadingAction)),
            Avatar(
              key: const Key('ContactSettingsAvatar'),
              mxContent: avatarUrl,
              name: name,
              client: client,
              size: fullAvatarSize,
              trustworkBadge: _badge,
              onTap: onAvatarTap,
            ),
            Expanded(child: Center(child: trailingAction)),
          ],
        ),
        const SizedBox(height: 44),
        _withUnderlineChip(
          Container(
            width: idBlockWidth,
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: underlineColorFor(tokens)),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    key: const Key('ContactSettingsCopyId'),
                    onTap: () => copyId(context, mxid),
                    child: Text(
                      (idLabel ?? l10n.trustworkIdLabel)(
                        formatTrustworkId(mxid),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tokens.nameList.copyWith(
                        color: idColorFor(tokens),
                        letterSpacing: 1.1,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                _country(tokens, l10n),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _withUnderlineChip(Widget block) {
    final chip = underlineChip;
    if (chip == null) return block;
    // The chip straddles the underline; the bottom padding keeps its lower
    // half inside the hit-testable bounds.
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: underlineChipHeight / 2),
          child: block,
        ),
        SizedBox(height: underlineChipHeight, child: chip),
      ],
    );
  }

  Widget _collapsed(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    return SizedBox(
      height: collapsedHeight,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Avatar(
              mxContent: avatarUrl,
              name: name,
              client: client,
              size: AvatarSize.list.dimension,
              trustworkBadge: _badge,
              onTap: onAvatarTap,
            ),
          ),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _country(tokens, L10n.of(context), label: false),
          ),
        ],
      ),
    );
  }
}
