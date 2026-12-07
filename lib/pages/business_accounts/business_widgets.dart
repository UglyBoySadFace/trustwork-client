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
import 'package:fluffychat/widgets/trustwork/contact_list_row.dart';
import 'package:fluffychat/widgets/trustwork/top_fade.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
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

  /// Side inset of the body. Full-bleed list pages (people) pass zero and
  /// inset their headers themselves.
  final double horizontalInset;

  const BusinessScaffold({
    required this.title,
    required this.child,
    this.withScrolling = true,
    this.horizontalInset = inset,
    super.key,
  });

  /// Figma: buttons, section heads and rows sit 24 in from the frame.
  static const double inset = 24;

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
          innerPadding: EdgeInsets.symmetric(horizontal: horizontalInset),
          child: child,
        ),
      ),
    );
  }
}

/// Centred caps label over a hairline (Figma `WHAT IS SHARED HEAD` inside
/// `Frame 16`: `INVITATIONS TO BUSINESS ACCOUNTS`, `PEOPLE AND COMMS`...).
/// 36 tall: 8 padding, the 20pt labelled box with its bottom line, 8 padding.
class BusinessSectionHeader extends StatelessWidget {
  final String text;

  const BusinessSectionHeader(this.text, {super.key});

  static const double height = 36;

  /// Hairline: `LIGHT mode/Light:infoBG` (#BCCEFF) at 20%.
  static Color lineColorFor(TrustworkTokens tokens) =>
      TrustworkPalette.lightInfoBg.withValues(alpha: 0.2);

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Container(
        height: 20,
        padding: const EdgeInsets.only(top: 6, bottom: 3),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: lineColorFor(tokens))),
        ),
        child: Text(
          text.toUpperCase(),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: tokens.btnNamesTxt.copyWith(
            color: tokens.onSurfaceStrong,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.9,
          ),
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

  /// List rows: the WhatsApp-sized list avatar (Figma `Avatar_LIST` 45).
  static const double listSize = 52;

  /// Incoming business call.
  static const double callSize = 98;

  /// Light-blue tile behind the glyph (raw `#DFE8FF` in the frames).
  static const Color tileColor = Color(0xFFDFE8FF);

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

/// Thin red cross of the design's `fluent:dismiss-48-filled` (an 18pt X in
/// a 24pt box).
class BusinessCross extends StatelessWidget {
  final Color color;
  final double size;

  const BusinessCross({required this.color, this.size = 24, super.key});

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _CrossPainter(color)),
  );
}

class _CrossPainter extends CustomPainter {
  final Color color;

  _CrossPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final inset = size.width / 8;
    final paint = Paint()
      ..color = color
      ..strokeWidth = size.width / 16
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(
        Offset(inset, inset),
        Offset(size.width - inset, size.height - inset),
        paint,
      )
      ..drawLine(
        Offset(size.width - inset, inset),
        Offset(inset, size.height - inset),
        paint,
      );
  }

  @override
  bool shouldRepaint(_CrossPainter oldDelegate) => oldDelegate.color != color;
}

/// The design's 38pt answer pills (Figma `PROVIDE` / `DECLINE`): a hugging
/// pill with 25/11 padding, a leading glyph and an 11pt label.
class _BusinessPill extends StatelessWidget {
  final String label;
  final Widget icon;
  final double gap;
  final Color fill;
  final Color stroke;
  final VoidCallback? onPressed;

  const _BusinessPill({
    required this.label,
    required this.icon,
    required this.gap,
    required this.fill,
    required this.stroke,
    required this.onPressed,
  });

  static const double height = 38;

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final enabled = onPressed != null;
    const shape = StadiumBorder();
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: Material(
        color: fill,
        shape: shape.copyWith(side: BorderSide(color: stroke)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 100, minHeight: height),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  icon,
                  SizedBox(width: gap),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tokens.nameList.copyWith(color: tokens.white),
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

/// Green answer pill (Figma `PROVIDE`: #00B40C at 60% with a 30% stroke and
/// a check).
class BusinessAcceptButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const BusinessAcceptButton({
    required this.label,
    required this.onPressed,
    super.key,
  });

  static const Color green = Color(0xFF00B40C);

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    return _BusinessPill(
      label: label,
      icon: Icon(Icons.check, color: tokens.white, size: 18),
      gap: 8,
      fill: green.withValues(alpha: 0.6),
      stroke: green.withValues(alpha: 0.3),
      onPressed: onPressed,
    );
  }
}

/// Red pill for the irreversible actions (Figma `DECLINE`: `Decline`,
/// `Cancel the application`, `Remove from business account`): #EA0000 at
/// 20% with a full red stroke and a thin red cross.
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
    return _BusinessPill(
      label: label,
      icon: BusinessCross(color: tokens.decline),
      gap: 9,
      fill: tokens.decline.withValues(alpha: 0.2),
      stroke: tokens.decline,
      onPressed: onPressed,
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
      style: TextButton.styleFrom(
        foregroundColor: tokens.decline,
        minimumSize: const Size(0, 32),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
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

/// Small blue text action with an icon (Figma `Add new`, `Cancel invite`,
/// `Add user`): `Dark Motif Blue` glyph and 11pt label, 3pt apart.
class BusinessTextAction extends StatelessWidget {
  final String label;

  /// A Material glyph, or pass [twIcon] instead.
  final IconData? icon;
  final TwIconData? twIcon;
  final double iconSize;
  final VoidCallback? onPressed;

  const BusinessTextAction({
    required this.label,
    required this.onPressed,
    this.icon,
    this.twIcon,
    this.iconSize = 20,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final color = onPressed == null ? tokens.neutralLight : tokens.motifBlue;
    final twIcon = this.twIcon;
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(tokens.radiusPill),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (twIcon != null)
                TwIcon(twIcon, color: color, size: iconSize)
              else
                Icon(icon, color: color, size: iconSize),
              const SizedBox(width: 3),
              Text(label, style: tokens.nameList.copyWith(color: color)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Large tappable title row (Figma `Menu options`: `People in the account`,
/// `Communications`, `Cancel business account`...): 48 tall, `Heads` 16/700
/// title 10 in, motif-blue hairline at 30%.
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

  static const double height = 48;

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: height),
        padding: const EdgeInsets.only(left: 5),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: tokens.motifBlue.withValues(alpha: 0.3)),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: tokens.heads.copyWith(
                  color: color ?? tokens.onSurfaceStrong,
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

  /// Above and below the logo (Figma rows: 6 over a 45 tile in 60).
  static const double verticalPadding = 10;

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
        padding: const EdgeInsets.symmetric(vertical: verticalPadding),
        child: Row(
          children: [
            logo,
            const SizedBox(width: ContactListRow.avatarGap),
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
                      fontSize: ContactListRow.nameFontSize,
                      height: 1.25,
                      letterSpacing: 0,
                    ),
                  ),
                  if (subtitle case final subtitle?)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        subtitle,
                        style: tokens.btnNamesTxt.copyWith(
                          color: ContactListRow.secondaryColorFor(tokens),
                          fontSize: ContactListRow.previewFontSize,
                          height: 1.3,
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
                  height: 14 / 9,
                  letterSpacing: 0.9,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                empty ? l10n.businessClaimHint : description!,
                style: tokens.btnNamesTxt.copyWith(
                  color: empty ? tokens.neutralLight : tokens.onSurfaceStrong,
                  fontSize: ContactListRow.previewFontSize,
                  height: 1.3,
                  letterSpacing: 0,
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

/// What the admin picked on the [showBusinessLogoSheet].
enum BusinessLogoAction { change, remove }

/// Colours of the logo sheets (Figma `contextMenuLogo` 1716:5279 and
/// `RemoveLogoContexMenu` 1718:5302). Raw in the frames, no named styles.
abstract final class BusinessLogoSheetColors {
  static const Color fill = Color(0xFF222D43);
  static const Color stroke = Color(0xFF39465D);
  static const Color handle = Color(0xFF69758A);
  static const Color title = Color(0xFFE2E8F3);
  static const Color secondary = Color(0xFFB5BED0);
  static const Color destructive = Color(0xFFE98C8C);
  static const Color destructiveFill = Color(0xFFA7434D);
}

/// The navy card both logo sheets share: 345 wide, a grab handle, a 20pt
/// inset. Floats 24 above the bottom edge like the frames.
class _BusinessLogoSheetFrame extends StatelessWidget {
  final List<Widget> children;

  const _BusinessLogoSheetFrame({required this.children});

  static const double width = 345;
  static const double radius = 20;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: width),
          child: Material(
            color: BusinessLogoSheetColors.fill,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radius),
              side: const BorderSide(color: BusinessLogoSheetColors.stroke),
            ),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 9, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 32,
                      height: 4,
                      decoration: BoxDecoration(
                        color: BusinessLogoSheetColors.handle,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...children,
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

TextStyle _sheetText(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color color = BusinessLogoSheetColors.title,
}) => TextStyle(
  fontFamily: TrustworkTokens.uiFontFamily,
  fontSize: size,
  fontWeight: weight,
  height: 1.21,
  color: color,
);

/// "Company logo" sheet (Figma `contextMenuLogo`): Change logo, red Remove
/// logo, Cancel. Resolves to the choice, or null when cancelled. Pass
/// [canRemove] false when there is no logo yet (only "Change logo" then).
Future<BusinessLogoAction?> showBusinessLogoSheet(
  BuildContext context, {
  bool canRemove = true,
}) => showModalBottomSheet<BusinessLogoAction>(
  context: context,
  useRootNavigator: true,
  backgroundColor: Colors.transparent,
  elevation: 0,
  builder: (context) => BusinessLogoSheet(canRemove: canRemove),
);

/// The content of [showBusinessLogoSheet]; public for tests and goldens.
class BusinessLogoSheet extends StatelessWidget {
  final bool canRemove;

  const BusinessLogoSheet({this.canRemove = true, super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    Widget item({
      required Key key,
      required IconData icon,
      required String label,
      required Color color,
      required BusinessLogoAction value,
    }) => InkWell(
      key: key,
      onTap: () => Navigator.of(context).pop(value),
      child: SizedBox(
        height: 48,
        child: Row(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 10),
            Text(label, style: _sheetText(15, color: color)),
          ],
        ),
      ),
    );
    const divider = Divider(
      height: 1,
      thickness: 1,
      color: BusinessLogoSheetColors.stroke,
    );
    return _BusinessLogoSheetFrame(
      children: [
        Text(
          l10n.businessCompanyLogo,
          style: _sheetText(18, weight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        item(
          key: const Key('BusinessLogoChange'),
          icon: Icons.image_outlined,
          label: l10n.businessChangeLogo,
          color: BusinessLogoSheetColors.title,
          value: BusinessLogoAction.change,
        ),
        divider,
        if (canRemove) ...[
          item(
            key: const Key('BusinessLogoRemove'),
            icon: Icons.delete_outline,
            label: l10n.businessRemoveLogo,
            color: BusinessLogoSheetColors.destructive,
            value: BusinessLogoAction.remove,
          ),
          divider,
        ],
        InkWell(
          onTap: () => Navigator.of(context).pop(),
          child: SizedBox(
            height: 52,
            child: Center(
              child: Text(
                l10n.cancel,
                style: _sheetText(15, color: BusinessLogoSheetColors.secondary),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// "Remove company logo?" (Figma `RemoveLogoContexMenu`): true only when the
/// admin confirmed.
Future<bool> confirmRemoveBusinessLogo(BuildContext context) async =>
    await showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (context) => const BusinessRemoveLogoSheet(),
    ) ??
    false;

/// The content of [confirmRemoveBusinessLogo]; public for tests and goldens.
class BusinessRemoveLogoSheet extends StatelessWidget {
  const BusinessRemoveLogoSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return _BusinessLogoSheetFrame(
      children: [
        Text(
          l10n.businessRemoveLogoTitle,
          style: _sheetText(18, weight: FontWeight.w700),
        ),
        const SizedBox(height: 7),
        Text(
          l10n.businessRemoveLogoBody,
          style: _sheetText(13, color: BusinessLogoSheetColors.secondary),
        ),
        const SizedBox(height: 16),
        Material(
          color: BusinessLogoSheetColors.destructiveFill,
          borderRadius: BorderRadius.circular(10),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: const Key('BusinessLogoRemoveConfirm'),
            onTap: () => Navigator.of(context).pop(true),
            child: SizedBox(
              height: 44,
              child: Center(
                child: Text(
                  l10n.businessRemoveLogo,
                  style: _sheetText(
                    14,
                    weight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
        InkWell(
          onTap: () => Navigator.of(context).pop(false),
          child: SizedBox(
            height: 48,
            child: Center(
              child: Text(
                l10n.cancel,
                style: _sheetText(14, color: BusinessLogoSheetColors.secondary),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The whole "change the company logo" interaction, for every screen that
/// edits one: with a logo, the [showBusinessLogoSheet] (change / remove,
/// removal confirmed by [confirmRemoveBusinessLogo]); without one, straight
/// to the picker. Returns null when nothing changed.
Future<BusinessLogoChange?> changeBusinessLogo(
  BuildContext context, {
  required bool hasLogo,
}) async {
  if (hasLogo) {
    final action = await showBusinessLogoSheet(context);
    if (action == null || !context.mounted) return null;
    if (action == BusinessLogoAction.remove) {
      final confirmed = await confirmRemoveBusinessLogo(context);
      return confirmed ? const BusinessLogoChange.removed() : null;
    }
  }
  final url = await pickAndUploadBusinessLogo(context);
  return url == null ? null : BusinessLogoChange.uploaded(url);
}

/// Outcome of [changeBusinessLogo].
@immutable
class BusinessLogoChange {
  /// The new `mxc://` URI; null when the logo was removed.
  final String? logoUrl;

  const BusinessLogoChange.uploaded(String this.logoUrl);
  const BusinessLogoChange.removed() : logoUrl = null;

  bool get removed => logoUrl == null;
}
