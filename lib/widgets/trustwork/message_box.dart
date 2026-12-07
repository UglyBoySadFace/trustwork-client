import 'package:flutter/material.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/widgets/adaptive_dialogs/show_ok_cancel_alert_dialog.dart';

/// Figma `Message Box` (1611:4305): a navy card with a large headline, a grey
/// message and text buttons in a row, each right-aligned in its slot. Used by
/// the business-account confirmations (1611:4307, 1617:4349, 1617:4358,
/// 1617:4367, 1625:26277, 1625:26305).
///
/// The design only exists in dark; light mode keeps the layout on the
/// theme's surface colours.
class MessageBox extends StatelessWidget {
  final String title;
  final String? message;
  final String okLabel;

  /// Null for a single-button box (`User invited`).
  final String? cancelLabel;

  const MessageBox({
    required this.title,
    required this.okLabel,
    this.message,
    this.cancelLabel,
    super.key,
  });

  /// Box fill and button colour (raw in the component, no named style).
  static const Color fill = Color(0xFF19294D);
  static const Color messageColor = Color(0xFFA3AABD);
  static const Color buttonColor = Color(0xFF3D54A2);

  static const double radius = 30;
  static const double maxWidth = 323;
  static const EdgeInsets padding = EdgeInsets.fromLTRB(23, 23, 15, 7);

  /// Headline → message.
  static const double titleGap = 9;

  /// Text → buttons.
  static const double contentGap = 30;

  /// Between the button slots.
  static const double buttonGap = 11;
  static const double buttonHeight = 57;

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final titleColor = dark ? tokens.white : theme.colorScheme.onSurface;
    final bodyColor = dark ? messageColor : theme.colorScheme.onSurfaceVariant;
    final actionColor = dark ? buttonColor : tokens.infoCall;
    final cancelLabel = this.cancelLabel;
    final message = this.message;

    Widget button(String label, OkCancelResult result, {Key? key}) => Expanded(
      child: InkWell(
        key: key,
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).pop(result),
        child: SizedBox(
          height: buttonHeight,
          child: Align(
            alignment: Alignment.centerRight,
            child: Text(
              label,
              textAlign: TextAlign.right,
              style: tokens.nameList.copyWith(
                color: actionColor,
                fontSize: 14,
                height: 17.64 / 14,
                fontWeight: FontWeight.w500,
                letterSpacing: 0,
              ),
            ),
          ),
        ),
      ),
    );

    return Dialog(
      backgroundColor: dark ? fill : theme.colorScheme.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: padding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  title,
                  style: tokens.callerName.copyWith(color: titleColor),
                ),
              ),
              if (message != null) ...[
                const SizedBox(height: titleGap),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    message,
                    style: tokens.heads.copyWith(
                      color: bodyColor,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: contentGap - 6),
              Row(
                children: [
                  if (cancelLabel != null) ...[
                    button(
                      cancelLabel,
                      OkCancelResult.cancel,
                      key: const Key('MessageBoxCancel'),
                    ),
                    const SizedBox(width: buttonGap),
                  ],
                  button(
                    okLabel,
                    OkCancelResult.ok,
                    key: const Key('MessageBoxOk'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shows a [MessageBox] with OK and Cancel. Resolves to null when dismissed.
Future<OkCancelResult?> showMessageBox({
  required BuildContext context,
  required String title,
  String? message,
  String? okLabel,
  String? cancelLabel,
}) => showDialog<OkCancelResult>(
  context: context,
  useRootNavigator: true,
  builder: (context) => MessageBox(
    title: title,
    message: message,
    okLabel: okLabel ?? L10n.of(context).ok,
    cancelLabel: cancelLabel ?? L10n.of(context).cancel,
  ),
);

/// Shows a single-button [MessageBox] (`User invited`, the WIP notices).
Future<OkCancelResult?> showMessageBoxOk({
  required BuildContext context,
  required String title,
  String? message,
  String? okLabel,
}) => showDialog<OkCancelResult>(
  context: context,
  useRootNavigator: true,
  builder: (context) => MessageBox(
    title: title,
    message: message,
    okLabel: okLabel ?? L10n.of(context).ok,
  ),
);
