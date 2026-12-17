import 'package:flutter/material.dart';

import 'package:matrix/matrix.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/business_accounts/business_widgets.dart';
import 'package:fluffychat/pages/dialer/view_model/caller_identity_view_model.dart';
import 'package:fluffychat/pages/extra_ids/extra_id_widgets.dart';
import 'package:fluffychat/pages/onboarding/phone/model/country_prefix.dart';
import 'package:fluffychat/utils/trustwork_identity.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/trustwork/ringing.dart';

/// Flag emoji of the country whose calling code starts the Trustwork ID
/// (`420 776…` → 🇨🇿), or null when it is not one the app knows.
String? flagForTrustworkId(String trustworkId) {
  final digits = trustworkId.replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return null;
  CountryPrefix? best;
  for (final prefix in CountryPrefix.all) {
    final code = prefix.dialCode.substring(1);
    if (digits.startsWith(code) &&
        (best == null || code.length > best.dialCode.length - 1)) {
      best = prefix;
    }
  }
  return best?.flagEmoji;
}

/// What the status line under the caller name shows.
enum CallerHeaderStatus {
  /// Incoming and still ringing: no status line (the pill says it).
  incoming,

  /// Outgoing and ringing: [Ringing] + "Ringing".
  ringing,
  connecting,

  /// Call duration.
  connected,

  /// [CallerHeader.endReason].
  ended,
  none,
}

/// Caller block of the call screen (Figma `caller_info_incoming` + `Call
/// Indicator`): direction pill, avatar, name, "CALLER IS NOT YOUR CONTACT",
/// TRUSTWORK ID, optional country and the status line.
///
/// A caller who dialled one of my Extra IDs (Figma 1738:4694) gets that
/// Extra ID's picture and "CALLING BECAUSE: <LABEL>" on top, and a smaller
/// avatar, so the ID line stays where it is on the plain frame.
class CallerHeader extends StatelessWidget {
  final CallerIdentity identity;
  final CallerHeaderStatus status;
  final Duration? duration;

  /// Why the call is over: declined, busy, no answer…
  final String? endReason;

  /// Only when the caller shared it (no placeholder).
  final String? country;
  final Uri? avatarUrl;
  final Client? client;
  final bool animateRinging;

  /// Post-call summary: red "CALL REJECTED" pill instead of the direction.
  final bool rejected;

  /// Opacity of everything under the pill (the summary dims the caller).
  final double contentOpacity;

  const CallerHeader({
    required this.identity,
    required this.status,
    this.duration,
    this.endReason,
    this.country,
    this.avatarUrl,
    this.client,
    this.animateRinging = true,
    this.rejected = false,
    this.contentOpacity = 1,
    super.key,
  });

  // Frame metrics from Dark-2 / Dark-3 (y: pill 126, avatar 172, name 288,
  // badge 327, ID 357, country 376).
  static const double pillHeight = 19;
  static const double pillToContent = 27;
  static const double avatarToName = 20;
  static const double nameToBadge = 9;
  static const double badgeToId = 13;
  static const double idToCountry = 5;
  static const double badgeHeight = 17;

  // Extra ID frame 1738:4694 (y: pill 126, picture 151, label 273, avatar
  // 303, name 361 — the ID line lands at 430 as on Dark-2).
  static const double pillToExtraId = 6;
  static const double extraIdPictureToLabel = 6;
  static const double extraIdLabelToAvatar = 16;
  static const double extraIdAvatarSize = 48;
  static const double extraIdAvatarToName = 10;

  /// `Inter 700 8px` (pill, badge) and `Inter 600 8px` (status): no named
  /// text style in the snapshot.
  static const double smallCapsFontSize = 8;

  static TextStyle smallCapsStyle(
    TrustworkTokens tokens, {
    FontWeight weight = FontWeight.w700,
  }) => tokens.btnNamesTxt.copyWith(
    fontFamily: TrustworkTokens.uiFontFamily,
    fontSize: smallCapsFontSize,
    height: 1.25,
    fontWeight: weight,
    letterSpacing: 0.8,
  );

  static Color secondaryColorFor(
    TrustworkTokens tokens,
    Brightness brightness,
  ) => brightness == Brightness.dark
      ? tokens.neutralLight
      : tokens.onSurfaceStrong;

  /// Claim and "Calling by:" of the business frame: Inter 10/400.
  static TextStyle businessSmallStyle(TrustworkTokens tokens) =>
      tokens.btnNamesTxt.copyWith(
        fontFamily: TrustworkTokens.uiFontFamily,
        fontSize: 10,
        height: 1.21,
        fontWeight: FontWeight.w400,
        letterSpacing: 0,
        color: tokens.onSurfaceStrong,
      );

  /// Avatar is hidden for outgoing calls to strangers (Dark-3: ID only).
  static bool showsAvatar(CallerIdentity identity) =>
      !(identity.isOutgoing && identity.isStranger);

  static String formatDuration(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    final hours = d.inHours;
    final minutes = two(d.inMinutes.remainder(60));
    final seconds = two(d.inSeconds.remainder(60));
    return hours > 0 ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final brightness = Theme.of(context).brightness;
    final l10n = L10n.of(context);
    final secondary = secondaryColorFor(tokens, brightness);
    final orangeName = identity.showNotContactBadge;
    final peer = identity.peerMxid;

    Widget name = Text(
      identity.name,
      key: const Key('CallerHeaderName'),
      textAlign: TextAlign.center,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: tokens.callerName.copyWith(
        color: orangeName ? tokens.white : tokens.onSurfaceStrong,
      ),
    );
    if (orangeName) {
      name = ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: tokens.unknownCallerGrad.createShader,
        child: name,
      );
    }

    final statusLine = switch (status) {
      CallerHeaderStatus.ringing => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Ringing(
            color: brightness == Brightness.dark
                ? tokens.white
                : tokens.onSurfaceStrong,
            animate: animateRinging,
          ),
          const SizedBox(width: 8),
          Text(
            l10n.ringing,
            style: smallCapsStyle(
              tokens,
              weight: FontWeight.w600,
            ).copyWith(color: secondary),
          ),
        ],
      ),
      CallerHeaderStatus.connecting => Text(
        l10n.callConnecting,
        style: smallCapsStyle(tokens).copyWith(color: secondary),
      ),
      CallerHeaderStatus.connected when duration != null => Text(
        formatDuration(duration!),
        style: tokens.nameList.copyWith(color: secondary),
      ),
      CallerHeaderStatus.ended when endReason != null => Text(
        endReason!,
        key: const Key('CallerHeaderEndReason'),
        textAlign: TextAlign.center,
        style: tokens.nameList.copyWith(color: secondary),
      ),
      _ => null,
    };

    final business = identity.business;
    final extraId = identity.extraId;
    final details = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Reached through one of my Extra IDs: why they are calling.
        if (extraId != null) ...[
          ExtraIdPicture(
            key: const Key('CallerHeaderExtraIdPicture'),
            pictureUrl: extraId.pictureUrl,
            size: ExtraIdPicture.callSize,
            client: client,
          ),
          const SizedBox(height: extraIdPictureToLabel),
          Text(
            l10n.extraIdCallingBecause(extraId.label).toUpperCase(),
            key: const Key('CallerHeaderExtraIdLabel'),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: tokens.nameList.copyWith(
              color: secondary,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: extraIdLabelToAvatar),
        ],
        // Business call (Figma `Receiving a call from a business account`):
        // the company leads, the person is "Calling by".
        if (business != null) ...[
          BusinessLogo(
            key: const Key('CallerHeaderBusinessLogo'),
            logoUrl: business.logoUrl,
            size: BusinessLogo.callSize,
            client: client,
          ),
          const SizedBox(height: avatarToName - 2),
          Text(
            business.name,
            key: const Key('CallerHeaderBusinessName'),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: tokens.callerName.copyWith(color: tokens.onSurfaceStrong),
          ),
          if (business.description case final claim? when claim.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                claim.trim(),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: businessSmallStyle(tokens),
              ),
            ),
          const SizedBox(height: 28),
          Text(
            l10n.businessCallingBy,
            textAlign: TextAlign.center,
            style: businessSmallStyle(tokens),
          ),
          const SizedBox(height: 3),
          Text(
            identity.name,
            key: const Key('CallerHeaderName'),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tokens.nameList.copyWith(
              color: tokens.onSurfaceStrong,
              letterSpacing: 0,
            ),
          ),
        ] else ...[
          if (showsAvatar(identity)) ...[
            Avatar(
              mxContent: identity.isContact ? avatarUrl : null,
              name: identity.isContact ? identity.name : null,
              client: client,
              size: extraId != null
                  ? extraIdAvatarSize
                  : AvatarSize.big.dimension,
              identity: identity.isContact
                  ? AvatarIdentity.known
                  : AvatarIdentity.unknown,
              trustworkBadge: peer != null && isTrustworkUser(peer),
            ),
            SizedBox(
              height: extraId != null ? extraIdAvatarToName : avatarToName,
            ),
          ],
          name,
        ],
        // A business caller's ID and country come first, the badge last.
        if (business == null && identity.showNotContactBadge) ...[
          const SizedBox(height: nameToBadge),
          const _NotContactBadge(),
        ],
        if (identity.showTrustworkId) ...[
          SizedBox(height: business == null ? badgeToId : idToCountry),
          Text(
            l10n.trustworkIdLabel(identity.trustworkId),
            key: const Key('CallerHeaderTrustworkId'),
            textAlign: TextAlign.center,
            style: tokens.nameList.copyWith(
              color: secondary,
              letterSpacing: 1.1,
            ),
          ),
        ],
        if (country case final country? when country.isNotEmpty) ...[
          const SizedBox(height: idToCountry),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // The business frame (1583:25814) leads with the flag of the
              // number's country.
              if (business != null)
                if (flagForTrustworkId(identity.trustworkId) case final flag?)
                  Padding(
                    padding: const EdgeInsets.only(right: 3),
                    child: Text(
                      flag,
                      style: tokens.nameList.copyWith(fontSize: 13, height: 1),
                    ),
                  ),
              Text(
                country.toUpperCase(),
                key: const Key('CallerHeaderCountry'),
                style: tokens.btnNamesTxt.copyWith(
                  color: secondary,
                  fontWeight: FontWeight.w600,
                  letterSpacing: business == null ? 1.1 : 0.9,
                ),
              ),
            ],
          ),
        ],
        if (business != null && identity.showNotContactBadge) ...[
          const SizedBox(height: badgeToId),
          _NotContactBadge(label: l10n.businessNotInContacts),
        ],
        if (statusLine != null) ...[const SizedBox(height: 8), statusLine],
      ],
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        rejected
            ? const _RejectedPill()
            : _DirectionPill(outgoing: identity.isOutgoing),
        SizedBox(
          height: identity.extraId != null ? pillToExtraId : pillToContent,
        ),
        contentOpacity < 1
            ? Opacity(opacity: contentOpacity, child: details)
            : details,
      ],
    );
  }
}

class _RejectedPill extends StatelessWidget {
  const _RejectedPill();

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    return Container(
      key: const Key('CallerHeaderRejectedPill'),
      height: CallerHeader.pillHeight,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: tokens.declineWindowFill,
        border: Border.all(color: tokens.declineWindowStroke),
        borderRadius: BorderRadius.circular(tokens.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.phone_disabled, size: 12, color: tokens.decline),
          const SizedBox(width: 7),
          Text(
            L10n.of(context).callRejectedIndicator,
            style: CallerHeader.smallCapsStyle(
              tokens,
            ).copyWith(color: tokens.decline),
          ),
        ],
      ),
    );
  }
}

class _DirectionPill extends StatelessWidget {
  final bool outgoing;

  const _DirectionPill({required this.outgoing});

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final l10n = L10n.of(context);
    return Container(
      height: CallerHeader.pillHeight,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: tokens.motifBlue.withValues(alpha: 0.15),
        border: Border.all(color: tokens.infoCall),
        borderRadius: BorderRadius.circular(tokens.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            outgoing ? Icons.phone_forwarded : Icons.phone_callback,
            size: 12,
            color: tokens.motifBlue,
          ),
          const SizedBox(width: 7),
          Text(
            outgoing ? l10n.outgoingCallIndicator : l10n.incomingCallIndicator,
            style: CallerHeader.smallCapsStyle(
              tokens,
            ).copyWith(color: tokens.motifBlue),
          ),
        ],
      ),
    );
  }
}

class _NotContactBadge extends StatelessWidget {
  /// Defaults to "CALLER IS NOT YOUR CONTACT"; the business call says "Not
  /// in your contacts" in sentence case.
  final String? label;

  const _NotContactBadge({this.label});

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final grad = tokens.unknownCallerGrad;
    return Container(
      key: const Key('CallerHeaderNotContactBadge'),
      height: CallerHeader.badgeHeight,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: grad.begin,
          end: grad.end,
          stops: grad.stops,
          colors: [for (final c in grad.colors) c.withValues(alpha: 0.3)],
        ),
        border: Border.all(color: tokens.orange),
        borderRadius: BorderRadius.circular(tokens.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error, size: 10, color: tokens.orange),
          const SizedBox(width: 7),
          Text(
            label ?? L10n.of(context).callerNotYourContact,
            style: CallerHeader.smallCapsStyle(tokens).copyWith(
              color: label == null
                  ? tokens.orange
                  // Figma stacks 30% white on the orange label.
                  : Color.alphaBlend(
                      tokens.white.withValues(alpha: 0.3),
                      tokens.orange,
                    ),
              letterSpacing: label == null ? null : 0.48,
            ),
          ),
        ],
      ),
    );
  }
}
