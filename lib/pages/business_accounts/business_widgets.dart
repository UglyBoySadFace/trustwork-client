import 'package:flutter/material.dart';

import 'package:api_client/api_client.dart';
import 'package:collection/collection.dart';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/business/business_accounts_service.dart';
import 'package:fluffychat/utils/file_selector.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/widgets/future_loading_dialog.dart';
import 'package:fluffychat/widgets/layouts/max_width_body.dart';
import 'package:fluffychat/widgets/layouts/trustwork_background.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/mxc_image.dart';
import 'package:fluffychat/widgets/trustwork/basic_button.dart';
import 'package:fluffychat/widgets/trustwork/top_fade.dart';
import 'package:fluffychat/widgets/trustwork/upper_navbar.dart';

/// Root of the business-account screens, pushed over the current tab.
const String businessAccountsPath = '/business';

/// Longest company name / claim the middleware accepts (Figma `0/255`).
const int businessTextMaxLength = 255;

/// Page frame shared by the business screens: gradient, back + title bar and a
/// width-limited body.
class BusinessScaffold extends StatelessWidget {
  final String title;
  final Widget child;

  /// False for bodies that scroll themselves (lists).
  final bool withScrolling;

  const BusinessScaffold({
    required this.title,
    required this.child,
    this.withScrolling = true,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    return TrustworkBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: UpperNavBar(
          variant: UpperNavBarVariant.sectionHead,
          title: title,
          onBack: FluffyThemes.isColumnMode(context)
              ? null
              : () => Navigator.of(context).maybePop(),
          backgroundColor: TopFade.colorFor(tokens),
        ),
        body: MaxWidthBody(
          withScrolling: withScrolling,
          innerPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: child,
        ),
      ),
    );
  }
}

/// Centred caps label over a hairline (Figma `INVITATIONS TO BUSINESS
/// ACCOUNTS`, `PEOPLE AND COMMS`...). Same look as My Info's section head.
class BusinessSectionHeader extends StatelessWidget {
  final String text;

  const BusinessSectionHeader(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    return Container(
      margin: const EdgeInsets.only(top: 32, bottom: 4),
      padding: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: tokens.neutralLight.withValues(alpha: 0.5)),
        ),
      ),
      child: Text(
        text.toUpperCase(),
        textAlign: TextAlign.center,
        style: tokens.btnNamesTxt.copyWith(
          color: tokens.onSurfaceStrong,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.9,
        ),
      ),
    );
  }
}

/// The company logo: a square tile, as in every business design frame. Falls
/// back to a building glyph on the light-blue tile when there is no logo.
class BusinessLogo extends StatelessWidget {
  /// `mxc://` URI, or null.
  final String? logoUrl;
  final double size;
  final Client? client;

  const BusinessLogo({
    required this.logoUrl,
    this.size = listSize,
    this.client,
    super.key,
  });

  /// List rows (Figma 44pt tile).
  static const double listSize = 44;

  /// Incoming business call.
  static const double callSize = 98;

  /// Light-blue tile behind the glyph (raw `#DFE6FB` in the frames).
  static const Color tileColor = Color(0xFFDFE6FB);

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final uri = logoUrl == null ? null : Uri.tryParse(logoUrl!);
    Widget placeholder(BuildContext _) => ColoredBox(
      color: tileColor,
      child: Center(
        child: Icon(
          Icons.business_outlined,
          color: tokens.infoCall,
          size: size * 0.6,
        ),
      ),
    );
    return SizedBox.square(
      dimension: size,
      child: uri == null
          ? placeholder(context)
          : MxcImage(
              uri: uri,
              width: size,
              height: size,
              fit: BoxFit.cover,
              client: client,
              placeholder: placeholder,
            ),
    );
  }
}

/// Small "BUSINESS" tag for a contact who reached the user on behalf of a
/// company (chat list row).
class BusinessLabel extends StatelessWidget {
  /// The company, read out as the tooltip.
  final String businessName;

  const BusinessLabel({required this.businessName, super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final color = BasicButton.outlinedColorFor(
      tokens,
      Theme.of(context).brightness,
    );
    return Tooltip(
      message: businessName,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        decoration: BoxDecoration(
          border: Border.all(color: color),
          borderRadius: BorderRadius.circular(tokens.radiusPill),
        ),
        child: Text(
          L10n.of(context).businessLabel.toUpperCase(),
          style: tokens.btnNamesTxt.copyWith(
            color: color,
            fontSize: 9,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
      ),
    );
  }
}

/// Red pill for the irreversible actions (Figma `Decline`, `Cancel the
/// application`, `Remove from business account`): decline-window fill and
/// stroke with a cross.
class BusinessDestructiveButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const BusinessDestructiveButton({
    required this.label,
    required this.onPressed,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    const shape = StadiumBorder();
    return Material(
      color: tokens.declineWindowFill,
      shape: shape.copyWith(
        side: BorderSide(color: tokens.declineWindowStroke),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 11),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.close, color: tokens.decline, size: 22),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: tokens.ui16Medium.copyWith(
                    color: tokens.white,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Underlined red text action (Figma `Leave business account`).
class BusinessDestructiveLink extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const BusinessDestructiveLink({
    required this.label,
    required this.onPressed,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    return TextButton(
      onPressed: onPressed,
      child: Text(
        label,
        style: tokens.btnNamesTxt.copyWith(
          color: tokens.decline,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.9,
          decoration: TextDecoration.underline,
          decorationColor: tokens.decline,
        ),
      ),
    );
  }
}

/// Small blue text action with an icon (Figma `Edit`, `Add new`, `Cancel
/// invite`, `Add user`).
class BusinessTextAction extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  const BusinessTextAction({
    required this.label,
    required this.icon,
    required this.onPressed,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final color = onPressed == null
        ? tokens.neutralLight
        : BasicButton.outlinedColorFor(tokens, Theme.of(context).brightness);
    return TextButton.icon(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: color,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      icon: Icon(icon, size: 20, color: color),
      label: Text(
        label,
        style: tokens.nameList.copyWith(
          color: color,
          fontSize: 14,
          letterSpacing: 0,
        ),
      ),
    );
  }
}

/// Large tappable title row (Figma `People in the account`, `Communications`,
/// `Cancel business account`...).
class BusinessMenuRow extends StatelessWidget {
  final String title;
  final VoidCallback? onTap;
  final Widget? trailing;
  final Color? color;

  const BusinessMenuRow({
    required this.title,
    required this.onTap,
    this.trailing,
    this.color,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: tokens.infoCall.withValues(alpha: 0.4)),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: tokens.nameList.copyWith(
                  color: color ?? tokens.onSurfaceStrong,
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                  letterSpacing: 0,
                ),
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

/// Logo, name and a secondary line: one company in a list or a detail head.
class BusinessIdentityRow extends StatelessWidget {
  final String name;
  final String? subtitle;
  final String? logoUrl;
  final Widget? trailing;
  final VoidCallback? onTap;
  final VoidCallback? onLogoTap;

  /// Draws "Edit logo" over the tile (admin detail, creation).
  final bool editableLogo;

  const BusinessIdentityRow({
    required this.name,
    this.subtitle,
    this.logoUrl,
    this.trailing,
    this.onTap,
    this.onLogoTap,
    this.editableLogo = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final l10n = L10n.of(context);
    Widget logo = BusinessLogo(
      logoUrl: logoUrl,
      client: Matrix.of(context).client,
    );
    if (editableLogo) {
      logo = Stack(
        alignment: Alignment.center,
        children: [
          // No logo yet: the plain light tile carries the label. With a
          // logo, a light veil keeps the label readable over any artwork.
          if (logoUrl == null)
            const SizedBox.square(
              dimension: BusinessLogo.listSize,
              child: ColoredBox(color: BusinessLogo.tileColor),
            )
          else ...[
            logo,
            SizedBox.square(
              dimension: BusinessLogo.listSize,
              child: ColoredBox(
                color: BusinessLogo.tileColor.withValues(alpha: 0.6),
              ),
            ),
          ],
          Text(
            l10n.businessEditLogo,
            textAlign: TextAlign.center,
            style: tokens.btnNamesTxt.copyWith(
              color: tokens.black,
              fontSize: 11,
              height: 1.2,
              fontWeight: FontWeight.w700,
              decoration: TextDecoration.underline,
            ),
          ),
        ],
      );
    }
    if (onLogoTap != null) {
      logo = InkWell(onTap: onLogoTap, child: logo);
    }
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            logo,
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: tokens.nameList.copyWith(
                      color: tokens.onSurfaceStrong,
                      fontSize: 16,
                      letterSpacing: 0,
                    ),
                  ),
                  if (subtitle case final subtitle?)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        subtitle,
                        style: tokens.btnNamesTxt.copyWith(
                          color: tokens.neutralLight,
                          fontSize: 13,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

/// "What you do or your advertising claim" block with its value.
class BusinessClaim extends StatelessWidget {
  final String? description;
  final Widget? trailing;

  const BusinessClaim({required this.description, this.trailing, super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final l10n = L10n.of(context);
    final empty = description == null || description!.isEmpty;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.businessClaimLabel.toUpperCase(),
                style: tokens.btnNamesTxt.copyWith(
                  color: BasicButton.outlinedColorFor(
                    tokens,
                    Theme.of(context).brightness,
                  ),
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                empty ? l10n.businessClaimHint : description!,
                style: tokens.btnNamesTxt.copyWith(
                  color: empty ? tokens.neutralLight : tokens.onSurfaceStrong,
                  fontSize: 13,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// Centred spinner, or the load error with a retry pill.
class BusinessLoadState extends StatelessWidget {
  final String? error;
  final VoidCallback onRetry;

  const BusinessLoadState({
    required this.error,
    required this.onRetry,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final l10n = L10n.of(context);
    final error = this.error;
    if (error == null) {
      return const Padding(
        padding: EdgeInsets.all(48),
        child: Center(child: CircularProgressIndicator.adaptive()),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.cloud_off_outlined,
            color: Theme.of(context).colorScheme.error,
            size: 40,
          ),
          const SizedBox(height: 12),
          Text(
            error,
            textAlign: TextAlign.center,
            style: tokens.nameList.copyWith(color: tokens.onSurfaceStrong),
          ),
          const SizedBox(height: 20),
          BasicButton(
            label: l10n.tryAgain,
            icon: const Icon(Icons.refresh),
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}

/// "You have admin privileges" / "You are a regular user" for [account].
String businessRoleLine(L10n l10n, BusinessAccount account) =>
    BusinessAccountsService.isAdmin(account)
    ? l10n.businessYouAreAdmin
    : l10n.businessYouAreRegular;

/// What went wrong, in the user's words where the server gave any.
String businessErrorText(Object error, L10n l10n) => error is DioException
    ? TrustworkApiService.friendlyError(error)
    : l10n.oopsSomethingWentWrong;

void showBusinessError(BuildContext context, Object error) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(content: Text(businessErrorText(error, L10n.of(context)))),
  );
}

/// Lets the user pick an image and uploads it to the Matrix media repo.
/// Returns its `mxc://` URI, or null when cancelled or the upload failed.
Future<String?> pickAndUploadBusinessLogo(BuildContext context) async {
  final client = Matrix.of(context).client;
  final picked = await selectFiles(context, type: FileType.image);
  final file = picked.firstOrNull;
  if (file == null || !context.mounted) return null;
  final result = await showFutureLoadingDialog(
    context: context,
    future: () async =>
        client.uploadContent(await file.readAsBytes(), filename: file.name),
  );
  return result.result?.toString();
}
