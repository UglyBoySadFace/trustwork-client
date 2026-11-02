import 'dart:math';

import 'package:flutter/material.dart';

import 'package:matrix/matrix.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/widgets/mxc_image.dart';
import 'package:fluffychat/widgets/presence_builder.dart';
import 'package:fluffychat/widgets/trustwork/question_mark.dart';
import 'package:fluffychat/widgets/trustwork/tw_badge.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';

/// Figma `Avatar_LIST` / `Avatar_BIG` diameters. Pass `size: preset.dimension`;
/// any other numeric `size` still works as an override.
enum AvatarSize {
  list(52),
  big(96);

  final double dimension;
  const AvatarSize(this.dimension);
}

/// Whether the avatar belongs to an accepted contact ([known]) or not.
enum AvatarIdentity { known, unknown }

/// How an [AvatarIdentity.unknown] avatar without a picture is drawn:
/// [disc] = full orange `?` disc (Avatar_BIG / call screens), [ringed] =
/// astronaut or initials with an orange ring and `?` badge (CONTACT_list).
enum AvatarUnknownStyle { disc, ringed }

class Avatar extends StatelessWidget {
  final Uri? mxContent;
  final String? name;
  final double size;
  final void Function()? onTap;
  static const double defaultSize = 48;
  final Client? client;
  final String? presenceUserId;
  final Color? presenceBackgroundColor;
  final BorderRadius? borderRadius;
  final IconData? icon;
  final ShapeBorder? shapeBorder;
  final Color? backgroundColor;
  final Color? textColor;

  /// [AvatarIdentity.unknown] draws the orange ring and `?` badge, or the
  /// full orange `?` disc when there is no picture.
  final AvatarIdentity identity;

  /// Only affects [AvatarIdentity.unknown] without a picture.
  final AvatarUnknownStyle unknownStyle;

  /// Shows [TwBadge] in the bottom-right slot.
  final bool trustworkBadge;

  const Avatar({
    this.mxContent,
    this.name,
    this.size = defaultSize,
    this.onTap,
    this.client,
    this.presenceUserId,
    this.presenceBackgroundColor,
    this.borderRadius,
    this.shapeBorder,
    this.icon,
    this.backgroundColor,
    this.textColor,
    this.identity = AvatarIdentity.known,
    this.unknownStyle = AvatarUnknownStyle.disc,
    this.trustworkBadge = false,
    super.key,
  });

  /// First letters of the first two words of [name], upper-cased.
  static String initialsOf(String? name) {
    if (name == null) return '';
    return name
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(2)
        .map((word) => word.characters.first)
        .join()
        .toUpperCase();
  }

  /// `?` badge diameter relative to the avatar (Figma: 29 on 96, 15 on 45).
  static const double questionBadgeRatio = 0.31;

  static double ringWidthFor(double size) => max(1.5, size * 0.026);

  static double trustworkBadgeSizeFor(double size) => max(12, size * 0.27);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = TrustworkTokens.of(context);

    final initials = initialsOf(name);
    final unknown = identity == AvatarIdentity.unknown;
    final ringColor = unknown ? tokens.orange : tokens.motifBlue;
    final ringWidth = ringWidthFor(size);

    final noPic =
        mxContent == null ||
        mxContent.toString().isEmpty ||
        mxContent.toString() == 'null';
    final borderRadius = this.borderRadius ?? BorderRadius.circular(size / 2);
    final presenceUserId = this.presenceUserId;

    Widget ringed(Widget child) => Container(
      decoration: BoxDecoration(
        color: backgroundColor ?? TrustworkPalette.lightNavBarBottom,
        borderRadius: borderRadius,
        border: Border.all(color: ringColor, width: ringWidth),
      ),
      alignment: Alignment.center,
      child: child,
    );

    Widget astronaut() => ringed(
      TwIcon(
        TwIcons.astronaut,
        color: textColor ?? tokens.motifBlue,
        size: size * 0.62,
      ),
    );

    final Widget body;
    final ringedUnknown = unknown && unknownStyle == AvatarUnknownStyle.ringed;
    if (unknown && noPic && !ringedUnknown) {
      body = QuestionMark(
        variant: QuestionMarkVariant.orangeWhiteGlyph,
        size: size,
      );
    } else {
      body = Material(
        color: theme.brightness == Brightness.light
            ? Colors.white
            : Colors.black,
        shape:
            shapeBorder ??
            RoundedSuperellipseBorder(
              borderRadius: borderRadius,
              side: BorderSide.none,
            ),
        clipBehavior: Clip.antiAlias,
        child: noPic
            ? initials.isEmpty
                  ? astronaut()
                  : ringed(
                      Text(
                        initials,
                        textAlign: TextAlign.center,
                        textScaler: TextScaler.noScaling,
                        style: tokens.txts.copyWith(
                          color: textColor ?? tokens.motifBlue,
                          fontSize: size * 0.385,
                          height: 1,
                        ),
                      ),
                    )
            : Container(
                foregroundDecoration: unknown
                    ? BoxDecoration(
                        borderRadius: borderRadius,
                        border: Border.all(color: ringColor, width: ringWidth),
                      )
                    : null,
                child: MxcImage(
                  client: client,
                  borderRadius: borderRadius,
                  key: ValueKey(mxContent.toString()),
                  cacheKey: '${mxContent}_$size',
                  uri: mxContent,
                  fit: BoxFit.cover,
                  width: size,
                  height: size,
                  placeholder: (_) => astronaut(),
                ),
              ),
      );
    }

    // Slots: the `?` badge (unknown with a picture, or ringed) takes
    // bottom-right, then the Trustwork badge, then the presence dot takes the
    // first free slot.
    final questionBadge = unknown && (!noPic || ringedUnknown);
    final trustworkBadgeSlot = !trustworkBadge
        ? null
        : questionBadge
        ? _Slot.topRight
        : _Slot.bottomRight;
    final presenceSlot = !questionBadge && trustworkBadgeSlot == null
        ? _Slot.bottomRight
        : !(questionBadge && trustworkBadgeSlot != null)
        ? _Slot.topRight
        : null;

    final container = Stack(
      children: [
        SizedBox(width: size, height: size, child: body),
        if (questionBadge)
          Positioned(
            bottom: 0,
            right: 0,
            child: QuestionMark(
              variant: QuestionMarkVariant.orangeBlackGlyph,
              size: size * questionBadgeRatio,
            ),
          ),
        if (trustworkBadgeSlot != null)
          Positioned(
            bottom: trustworkBadgeSlot == _Slot.bottomRight ? 0 : null,
            top: trustworkBadgeSlot == _Slot.topRight ? 0 : null,
            right: 0,
            child: TwBadge(size: trustworkBadgeSizeFor(size)),
          ),
        if (presenceUserId != null && presenceSlot != null)
          PresenceBuilder(
            client: client,
            userId: presenceUserId,
            builder: (context, presence) {
              if (presence == null ||
                  (presence.presence == PresenceType.offline &&
                      presence.lastActiveTimestamp == null)) {
                return const SizedBox.shrink();
              }
              final dotColor = presence.presence.isOnline
                  ? Colors.green
                  : presence.presence.isUnavailable
                  ? Colors.orange
                  : Colors.grey;
              return Positioned(
                bottom: presenceSlot == _Slot.bottomRight ? -3 : null,
                top: presenceSlot == _Slot.topRight ? -3 : null,
                right: -3,
                child: Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: presenceBackgroundColor ?? theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(32),
                  ),
                  alignment: Alignment.center,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: dotColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        width: 1,
                        color: theme.colorScheme.surface,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
    if (onTap == null) return container;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(onTap: onTap, child: container),
    );
  }
}

enum _Slot { bottomRight, topRight }
