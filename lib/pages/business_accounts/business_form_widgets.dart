import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'business_widgets.dart';

/// Raw colours of the business creation, verification and edit frames
/// (1703:26466, 1724:4382, 1726:4382, 1726:4435). None is a named style.
abstract final class BusinessFormColors {
  /// Input stroke, placeholder, counter and the dashed "Add logo" tile.
  static const Color input = Color(0xFFA3AABD);

  /// Links and the "Add logo" / "Edit logo" labels (`#3B5CB6` under 30%
  /// white).
  static const Color link = Color(0xFF758DCC);

  /// The chevron after "Edit logo".
  static const Color chevron = Color(0xFF9FB6E9);

  /// The authorization checkbox and its line.
  static const Color checkbox = Color(0xFFD1D8E5);

  /// Field labels: `#3B5CB6` under a 30% white layer.
  static final Color label = Color.alphaBlend(
    TrustworkPalette.white.withValues(alpha: 0.3),
    TrustworkPalette.motifBlue,
  );

  /// Secondary copy (`#FFFFFF` at 60%).
  static final Color muted = TrustworkPalette.white.withValues(alpha: 0.6);

  /// "Company found" check.
  static const Color found = Color(0xFF009C0A);

  /// "Company not found" line (`#EA0000`; its text at 60%).
  static const Color notFound = Color(0xFFEA0000);

  /// Wrong code: digit strokes and the message.
  static const Color codeError = Color(0xFFE56B74);

  /// Disabled wide button.
  static const Color disabledFill = Color(0xFF29364F);
  static const Color disabledStroke = Color(0xFF39465D);
  static const Color disabledLabel = Color(0xFF778298);
}

/// Plus Jakarta Sans at a Figma size and line height.
TextStyle businessFormText(
  BuildContext context, {
  required double size,
  required double lineHeight,
  FontWeight weight = FontWeight.w400,
  double letterSpacing = 0,
  Color? color,
}) => TrustworkTokens.of(context).btnNamesTxt.copyWith(
  fontSize: size,
  height: lineHeight / size,
  fontWeight: weight,
  letterSpacing: letterSpacing,
  color: color,
);

/// Left-aligned caps label over a form field (`COMPANY ID (IČO)`,
/// `COMPANY DETAILS`...): 9/500, 14 line, 0.9 tracking.
class BusinessFieldLabel extends StatelessWidget {
  final String text;

  /// The verify and confirmation frames' lighter variant: 9/400, 11.34
  /// line, no tracking.
  final bool plain;

  const BusinessFieldLabel(this.text, {super.key}) : plain = false;

  const BusinessFieldLabel.plain(this.text, {super.key}) : plain = true;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: businessFormText(
      context,
      size: 9,
      lineHeight: plain ? 11.34 : 14,
      weight: plain ? FontWeight.w400 : FontWeight.w500,
      letterSpacing: plain ? 0 : 0.9,
      color: BusinessFormColors.label,
    ),
  );
}

/// Figma `InputBox`: 42 tall, 1px `#A3AABD` stroke, radius 10, 15/10
/// padding, 16/300 text.
class BusinessInputField extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final int maxLines;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  const BusinessInputField({
    required this.controller,
    required this.hintText,
    this.keyboardType,
    this.inputFormatters,
    this.maxLines = 1,
    this.enabled = true,
    this.onChanged,
    this.textInputAction,
    this.onSubmitted,
    super.key,
  });

  static const double height = 42;

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final text = businessFormText(
      context,
      size: 16,
      lineHeight: 20.16,
      weight: FontWeight.w300,
      color: tokens.onSurfaceStrong,
    );
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: BusinessFormColors.input),
    );
    return TextField(
      controller: controller,
      enabled: enabled,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      minLines: 1,
      maxLines: maxLines,
      onChanged: onChanged,
      textInputAction: textInputAction,
      onSubmitted: onSubmitted,
      style: text,
      cursorColor: tokens.onSurfaceStrong,
      decoration: InputDecoration(
        isDense: true,
        hintText: hintText,
        hintStyle: text.copyWith(color: BusinessFormColors.input),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: (height - 20.16 - 2) / 2,
        ),
        border: border,
        enabledBorder: border,
        disabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: const BorderSide(color: BusinessFormColors.link),
        ),
      ),
    );
  }
}

/// Whether [text] is over the server's description limit. Only an older
/// account's claim can be: new text is held to the limit as it is typed.
bool businessDescriptionTooLong(String text) =>
    text.characters.length > businessDescriptionMaxLength;

/// Holds the description to [businessDescriptionMaxLength] without cutting
/// text that is already longer (a claim saved under the old 255 limit): such
/// text may be edited but not grown, so the user sees all of it and shortens
/// it. `maxLength` on the field would instead truncate it at the first edit.
class BusinessDescriptionLengthFormatter extends TextInputFormatter {
  BusinessDescriptionLengthFormatter();

  final _limit = LengthLimitingTextInputFormatter(businessDescriptionMaxLength);

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final oldLength = oldValue.text.characters.length;
    if (oldLength <= businessDescriptionMaxLength) {
      return _limit.formatEditUpdate(oldValue, newValue);
    }
    return newValue.text.characters.length <= oldLength ? newValue : oldValue;
  }
}

/// The description box with its right-aligned `n/180` counter, red with a
/// hint to shorten it while the text is over the limit.
class BusinessDescriptionField extends StatelessWidget {
  final TextEditingController controller;
  final bool enabled;

  const BusinessDescriptionField({
    required this.controller,
    this.enabled = true,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BusinessFieldLabel(l10n.businessDescriptionLabel),
        const SizedBox(height: 10),
        BusinessInputField(
          key: const Key('BusinessDescriptionField'),
          controller: controller,
          hintText: l10n.businessDescriptionHint,
          inputFormatters: [BusinessDescriptionLengthFormatter()],
          maxLines: 4,
          enabled: enabled,
        ),
        const SizedBox(height: 10),
        ValueListenableBuilder(
          valueListenable: controller,
          builder: (context, value, _) {
            final tooLong = businessDescriptionTooLong(value.text);
            final style = businessFormText(
              context,
              size: 12,
              lineHeight: 15.12,
              weight: FontWeight.w300,
              color: tooLong
                  ? BusinessFormColors.codeError
                  : BusinessFormColors.input,
            );
            final counter = Text(
              '${value.text.characters.length}/$businessDescriptionMaxLength',
              key: const Key('BusinessDescriptionCounter'),
              textAlign: TextAlign.right,
              style: style,
            );
            if (!tooLong) return counter;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    l10n.businessDescriptionTooLong(
                      businessDescriptionMaxLength,
                    ),
                    key: const Key('BusinessDescriptionTooLong'),
                    style: style,
                  ),
                ),
                const SizedBox(width: 12),
                counter,
              ],
            );
          },
        ),
      ],
    );
  }
}

/// `COMPANY LOGO (OPTIONAL)` with the dashed "Add logo" tile or the logo
/// over "Edit logo ⌄". Always [height] below the label, as both frames are.
class BusinessLogoField extends StatelessWidget {
  final String? logoUrl;
  final VoidCallback? onEdit;

  const BusinessLogoField({required this.logoUrl, this.onEdit, super.key});

  /// Below the label: 20 + the 79 tile, or 10 + the 96 logo + 4 + the link.
  static const double height = 124;

  static const double logoSize = 96;

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final linkStyle = businessFormText(
      context,
      size: 11,
      lineHeight: 13.86,
      weight: FontWeight.w600,
      letterSpacing: 0.22,
      color: BusinessFormColors.link,
    );
    final logoUrl = this.logoUrl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BusinessFieldLabel(l10n.businessLogoOptional),
        SizedBox(
          height: height,
          child: Align(
            alignment: Alignment.topCenter,
            child: logoUrl == null
                ? Padding(
                    padding: const EdgeInsets.only(top: 20),
                    child: InkWell(
                      key: const Key('BusinessAddLogo'),
                      onTap: onEdit,
                      borderRadius: BorderRadius.circular(10),
                      child: CustomPaint(
                        painter: const _DashedRRectPainter(
                          color: BusinessFormColors.input,
                          radius: 10,
                        ),
                        child: SizedBox(
                          width: 80,
                          height: 79,
                          child: Column(
                            children: [
                              const SizedBox(height: 16),
                              const TwIcon(
                                TwIcons.imagePlus,
                                color: BusinessFormColors.input,
                                size: 24,
                              ),
                              const SizedBox(height: 10),
                              Text(l10n.businessAddLogo, style: linkStyle),
                            ],
                          ),
                        ),
                      ),
                    ),
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: 10),
                      InkWell(
                        onTap: onEdit,
                        borderRadius: BorderRadius.circular(10),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: BusinessLogo(
                            logoUrl: logoUrl,
                            size: logoSize,
                            client: Matrix.of(context).client,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      InkWell(
                        key: const Key('BusinessEditLogo'),
                        onTap: onEdit,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(l10n.businessEditLogo, style: linkStyle),
                            const SizedBox(width: 2),
                            const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 14,
                              color: BusinessFormColors.chevron,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  final Color color;
  final double radius;

  const _DashedRRectPainter({required this.color, required this.radius});

  static const double _dash = 2.5;
  static const double _gap = 2;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(0.5),
          Radius.circular(radius),
        ),
      );
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + _dash), paint);
        distance += _dash + _gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRRectPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}

/// "I confirm that I am authorized to represent this company.": an 11pt
/// square and a 10/400 line. The whole row toggles; 8 of padding above and
/// below widens the target without moving the drawn row.
class BusinessCheckboxRow extends StatelessWidget {
  final bool value;
  final String label;
  final ValueChanged<bool>? onChanged;

  const BusinessCheckboxRow({
    required this.value,
    required this.label,
    this.onChanged,
    super.key,
  });

  static const double touchPadding = 8;

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    return Semantics(
      checked: value,
      enabled: onChanged != null,
      child: InkWell(
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: touchPadding),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 11,
                height: 11,
                margin: const EdgeInsets.only(top: 1),
                decoration: BoxDecoration(
                  color: value ? tokens.infoCall : null,
                  border: Border.all(color: BusinessFormColors.checkbox),
                ),
                child: value
                    ? Icon(Icons.check, size: 9, color: tokens.white)
                    : null,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: businessFormText(
                    context,
                    size: 10,
                    lineHeight: 12.6,
                    letterSpacing: 1,
                    color: BusinessFormColors.checkbox,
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

/// Full-width `BASIC_Button` of the form frames: 45 tall, `#3B5CB6` with
/// the 30%-white ring, 11pt white label; disabled `#29364F` / `#39465D` /
/// `#778298`. [arrow] appends the frames' "→"; [busy] swaps the icon for a
/// spinner and disables the button.
class BusinessWideButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final Widget? icon;
  final bool arrow;
  final bool busy;
  final FontWeight fontWeight;

  const BusinessWideButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.arrow = false,
    this.busy = false,
    this.fontWeight = FontWeight.w600,
    super.key,
  });

  static const double height = 45;

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final enabled = onPressed != null && !busy;
    final fill = enabled ? tokens.infoCall : BusinessFormColors.disabledFill;
    final stroke = enabled
        ? Color.alphaBlend(tokens.white.withValues(alpha: 0.3), tokens.infoCall)
        : BusinessFormColors.disabledStroke;
    final color = enabled ? tokens.white : BusinessFormColors.disabledLabel;
    final icon = busy
        ? SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(strokeWidth: 2, color: color),
          )
        : this.icon;
    return Semantics(
      button: true,
      enabled: enabled,
      child: Material(
        color: fill,
        shape: StadiumBorder(side: BorderSide(color: stroke)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onPressed : null,
          child: SizedBox(
            height: height,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  IconTheme.merge(
                    data: IconThemeData(color: color, size: 26),
                    child: icon,
                  ),
                  const SizedBox(width: 5),
                ],
                Flexible(
                  child: Text(
                    arrow ? '$label →' : label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: businessFormText(
                      context,
                      size: 11,
                      lineHeight: 13.86,
                      weight: fontWeight,
                      letterSpacing: fontWeight == FontWeight.w600 ? 0.22 : 0,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Centred 11pt link ("Done", "Discard changes", "Resend code").
class BusinessFormLink extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final FontWeight fontWeight;
  final bool underline;

  const BusinessFormLink({
    required this.label,
    required this.onPressed,
    this.fontWeight = FontWeight.w700,
    this.underline = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final color = onPressed == null
        ? BusinessFormColors.disabledLabel
        : BusinessFormColors.link;
    return InkWell(
      onTap: onPressed,
      child: Text(
        label,
        style:
            businessFormText(
              context,
              size: 11,
              lineHeight: 13.86,
              weight: fontWeight,
              letterSpacing: fontWeight == FontWeight.w600 ? 0.22 : 0,
              color: color,
            ).copyWith(
              decoration: underline ? TextDecoration.underline : null,
              decorationColor: color,
            ),
      ),
    );
  }
}
