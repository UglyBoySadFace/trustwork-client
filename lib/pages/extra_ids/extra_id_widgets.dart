import 'package:flutter/material.dart';

import 'package:matrix/matrix.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/trustwork_identity.dart';
import 'package:fluffychat/widgets/mxc_image.dart';

/// Root of the Extra ID screens (Figma section `Extra IDs`, 1650:4191),
/// pushed over the My Info tab.
const String extraIdsPath = '/extra-ids';

/// Longest label / note the middleware accepts (Figma `0/100`, `0/255`).
const int extraIdLabelMaxLength = 100;
const int extraIdNoteMaxLength = 255;

/// Raw colours of the Extra ID frames that have no design token.
abstract final class ExtraIdColors {
  /// Input labels, "Add picture" / "Edit picture" (`#758DCC`).
  static const Color fieldLabel = Color(0xFF758DCC);

  /// Input stroke, placeholder and counter (`#A3AABD`).
  static const Color fieldStroke = Color(0xFFA3AABD);

  /// Intro and helper lines (`#878B95`).
  static const Color helper = Color(0xFF878B95);

  /// Section-head hairline (`#BCCEFF` at 20%).
  static const Color hairline = Color(0x33BCCEFF);

  /// Bottom sheets (`contextMenuLogo`, `RemoveLogoContexMenu`).
  static const Color sheet = Color(0xFF222D43);
  static const Color sheetStroke = Color(0xFF39465D);
  static const Color sheetHandle = Color(0xFF69758A);
  static const Color sheetTitle = Color(0xFFE2E8F3);
  static const Color sheetMuted = Color(0xFFB5BED0);
  static const Color sheetDestructive = Color(0xFFE98C8C);
  static const Color sheetDestructiveFill = Color(0xFFA7434D);
}

/// `42020000000201` → (`420 200 000 002`, `01`): the Trustwork number in
/// groups of three and the two-digit suffix, shown bold in the design.
(String, String) splitExtraId(String extraId) {
  final digits = extraId.replaceAll(RegExp(r'\D'), '');
  if (digits.length <= 2) return ('', digits);
  return (
    formatTrustworkId(digits.substring(0, digits.length - 2)),
    digits.substring(digits.length - 2),
  );
}

/// The whole Extra ID as text: `420 200 000 002 01`.
String formatExtraId(String extraId) {
  final (base, suffix) = splitExtraId(extraId);
  return base.isEmpty ? suffix : '$base $suffix';
}

/// `01`, `02`... — the suffix on its own.
String formatExtraIdNumber(int number) => number.toString().padLeft(2, '0');

/// `420 200 000 002 01` with the suffix in bold.
class ExtraIdNumberText extends StatelessWidget {
  final String extraId;
  final TextStyle style;

  const ExtraIdNumberText(this.extraId, {required this.style, super.key});

  @override
  Widget build(BuildContext context) {
    final (base, suffix) = splitExtraId(extraId);
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          if (base.isNotEmpty) TextSpan(text: '$base '),
          TextSpan(
            text: suffix,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
      semanticsLabel: formatExtraId(extraId),
    );
  }
}

/// The Extra ID picture as a rounded square, or the outlined image glyph
/// the list shows when there is none.
class ExtraIdPicture extends StatelessWidget {
  /// `mxc://` URI, or null.
  final String? pictureUrl;
  final double size;
  final Client? client;

  const ExtraIdPicture({
    required this.pictureUrl,
    this.size = listSize,
    this.client,
    super.key,
  });

  static const double listSize = 36;
  static const double formSize = 96;

  /// Incoming call through an Extra ID (Figma 1738:4694).
  static const double callSize = 116;

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final uri = pictureUrl == null ? null : Uri.tryParse(pictureUrl!);
    Widget placeholder(BuildContext _) => Center(
      child: Icon(
        Icons.image_outlined,
        color: tokens.onSurfaceStrong,
        size: size * 0.85,
      ),
    );
    final radius = BorderRadius.circular(size * 0.15);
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
              borderRadius: radius,
              placeholder: placeholder,
            ),
    );
  }
}

/// Figma `InputBox`: blue label, outlined field and a right-aligned counter.
class ExtraIdInputBox extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final int maxLength;
  final int maxLines;
  final bool enabled;
  final ValueChanged<String>? onChanged;

  const ExtraIdInputBox({
    required this.label,
    required this.hint,
    required this.controller,
    required this.maxLength,
    this.maxLines = 1,
    this.enabled = true,
    this.onChanged,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    // Figma: Plus Jakarta Sans 300, 16.
    final text = tokens.nameList.copyWith(
      fontSize: 16,
      height: 1.26,
      fontWeight: FontWeight.w300,
      letterSpacing: 0,
    );
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: color),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: tokens.nameList.copyWith(
            color: ExtraIdColors.fieldLabel,
            fontSize: 14,
            fontWeight: FontWeight.w500,
            letterSpacing: 0,
          ),
        ),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          enabled: enabled,
          maxLength: maxLength,
          minLines: 1,
          maxLines: maxLines,
          onChanged: onChanged,
          textCapitalization: TextCapitalization.sentences,
          style: text.copyWith(
            color: tokens.white,
            fontWeight: FontWeight.w400,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: text.copyWith(color: ExtraIdColors.fieldStroke),
            isDense: true,
            filled: false,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 11,
            ),
            border: border(ExtraIdColors.fieldStroke),
            enabledBorder: border(ExtraIdColors.fieldStroke),
            disabledBorder: border(ExtraIdColors.fieldStroke),
            focusedBorder: border(ExtraIdColors.fieldLabel),
            // Drawn below instead, flush with the field's right edge.
            counterText: '',
          ),
        ),
        const SizedBox(height: 4),
        Align(
          alignment: Alignment.centerRight,
          child: ValueListenableBuilder(
            valueListenable: controller,
            builder: (context, value, _) => Text(
              '${value.text.characters.length}/$maxLength',
              style: text.copyWith(
                color: ExtraIdColors.fieldStroke,
                fontSize: 12,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Dashed "Add picture" tile shown while the Extra ID has no picture.
class ExtraIdAddPictureTile extends StatelessWidget {
  final VoidCallback? onTap;

  const ExtraIdAddPictureTile({required this.onTap, super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: CustomPaint(
        painter: _DashedRRectPainter(color: ExtraIdColors.fieldStroke),
        child: SizedBox(
          width: 88,
          height: 80,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.add_photo_alternate_outlined,
                color: ExtraIdColors.fieldStroke,
                size: 24,
              ),
              const SizedBox(height: 8),
              Text(
                L10n.of(context).extraIdAddPicture,
                textAlign: TextAlign.center,
                style: tokens.nameList.copyWith(
                  color: ExtraIdColors.fieldLabel,
                  fontSize: 12,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  final Color color;

  const _DashedRRectPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          const Radius.circular(10),
        ).deflate(0.5),
      );
    const dash = 3.0, gap = 2.0;
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += dash + gap) {
        canvas.drawPath(metric.extractPath(d, d + dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRRectPainter old) => old.color != color;
}

enum ExtraIdPictureAction { change, remove }

/// Figma `contextMenuLogo`: change or remove the Extra ID picture.
Future<ExtraIdPictureAction?> showExtraIdPictureMenu(BuildContext context) {
  final l10n = L10n.of(context);
  return _showSheet<ExtraIdPictureAction>(
    context,
    builder: (context) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SheetTitle(l10n.extraIdPictureMenuTitle),
        const SizedBox(height: 4),
        _SheetRow(
          key: const Key('ExtraIdChangePicture'),
          icon: Icons.image_outlined,
          label: l10n.extraIdChangePicture,
          color: ExtraIdColors.sheetTitle,
          iconColor: ExtraIdColors.sheetMuted,
          onTap: () => Navigator.of(context).pop(ExtraIdPictureAction.change),
        ),
        const Divider(height: 1, color: ExtraIdColors.sheetStroke),
        _SheetRow(
          key: const Key('ExtraIdRemovePicture'),
          icon: Icons.delete_outline,
          label: l10n.extraIdRemovePicture,
          color: ExtraIdColors.sheetDestructive,
          onTap: () => Navigator.of(context).pop(ExtraIdPictureAction.remove),
        ),
        const Divider(height: 1, color: ExtraIdColors.sheetStroke),
        _SheetCancel(onTap: () => Navigator.of(context).pop()),
      ],
    ),
  );
}

/// Figma `RemoveLogoContexMenu`: confirms removing the picture.
Future<bool> confirmRemoveExtraIdPicture(BuildContext context) async {
  final l10n = L10n.of(context);
  final confirmed = await _showSheet<bool>(
    context,
    builder: (context) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SheetTitle(l10n.extraIdRemovePictureTitle),
        const SizedBox(height: 6),
        Text(
          l10n.extraIdRemovePictureMessage,
          style: const TextStyle(
            fontFamily: TrustworkTokens.uiFontFamily,
            fontSize: 13,
            color: ExtraIdColors.sheetMuted,
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          height: 44,
          child: FilledButton(
            key: const Key('ExtraIdRemovePictureConfirm'),
            style: FilledButton.styleFrom(
              backgroundColor: ExtraIdColors.sheetDestructiveFill,
              foregroundColor: Colors.white,
              shape: const StadiumBorder(),
              textStyle: const TextStyle(
                fontFamily: TrustworkTokens.uiFontFamily,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.extraIdRemovePicture),
          ),
        ),
        const SizedBox(height: 8),
        _SheetCancel(onTap: () => Navigator.of(context).pop(false)),
      ],
    ),
  );
  return confirmed == true;
}

Future<T?> _showSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) => showModalBottomSheet<T>(
  context: context,
  useRootNavigator: true,
  backgroundColor: Colors.transparent,
  elevation: 0,
  constraints: const BoxConstraints(maxWidth: 480),
  builder: (context) => SafeArea(
    minimum: const EdgeInsets.fromLTRB(24, 0, 24, 16),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: ExtraIdColors.sheet,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ExtraIdColors.sheetStroke),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 9, 20, 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 32,
                height: 4,
                decoration: BoxDecoration(
                  color: ExtraIdColors.sheetHandle,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 10),
            builder(context),
          ],
        ),
      ),
    ),
  ),
);

class _SheetTitle extends StatelessWidget {
  final String text;

  const _SheetTitle(this.text);

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontFamily: TrustworkTokens.uiFontFamily,
      fontSize: 18,
      fontWeight: FontWeight.w700,
      color: ExtraIdColors.sheetTitle,
    ),
  );
}

class _SheetRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color? iconColor;
  final VoidCallback onTap;

  const _SheetRow({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.iconColor,
    super.key,
  });

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Icon(icon, color: iconColor ?? color, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: TrustworkTokens.uiFontFamily,
                fontSize: 15,
                color: color,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _SheetCancel extends StatelessWidget {
  final VoidCallback onTap;

  const _SheetCancel({required this.onTap});

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onTap,
    style: TextButton.styleFrom(
      foregroundColor: ExtraIdColors.sheetMuted,
      padding: const EdgeInsets.symmetric(vertical: 14),
      textStyle: const TextStyle(
        fontFamily: TrustworkTokens.uiFontFamily,
        fontSize: 15,
      ),
    ),
    child: Text(L10n.of(context).cancel),
  );
}
