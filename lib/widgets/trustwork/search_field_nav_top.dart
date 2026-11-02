import 'package:flutter/material.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';

/// Figma `Search_field_Nav_Top`: a pill with a leading magnifier and an
/// inline clear ×, followed by a separate round cancel button.
///
/// Grey when idle, blue when [active].
class SearchFieldNavTop extends StatefulWidget {
  final TextEditingController controller;
  final VoidCallback onCancel;
  final ValueChanged<String>? onChanged;
  final bool active;

  /// Extra content at the end of the pill (e.g. a spinner or server button).
  final Widget? trailing;
  final FocusNode? focusNode;
  final String? hintText;
  final TextInputAction textInputAction;
  final bool autofocus;

  const SearchFieldNavTop({
    required this.controller,
    required this.onCancel,
    this.onChanged,
    this.active = false,
    this.trailing,
    this.focusNode,
    this.hintText,
    this.textInputAction = TextInputAction.search,
    this.autofocus = false,
    super.key,
  });

  /// Pill height and cancel-button diameter (Figma 29, enlarged to a
  /// WhatsApp/Signal sized field).
  static const double height = 42;
  static const double gap = 10;

  static Color pillColorFor(TrustworkTokens tokens, {required bool active}) =>
      active
      ? tokens.motifBlue.withValues(alpha: 0.4)
      : tokens.neutralLight.withValues(alpha: 0.3);

  /// Magnifier and inline clear disc colour.
  static Color glyphColorFor(TrustworkTokens tokens, {required bool active}) =>
      active ? tokens.motifBlue : tokens.black;

  static Color cancelColorFor(TrustworkTokens tokens, {required bool active}) =>
      active ? tokens.motifBlue : tokens.neutralLight;

  @override
  State<SearchFieldNavTop> createState() => _SearchFieldNavTopState();
}

class _SearchFieldNavTopState extends State<SearchFieldNavTop> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onText);
  }

  @override
  void didUpdateWidget(SearchFieldNavTop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onText);
      widget.controller.addListener(_onText);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onText);
    super.dispose();
  }

  void _onText() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final theme = Theme.of(context);
    final l10n = L10n.of(context);
    final active = widget.active;
    final glyph = SearchFieldNavTop.glyphColorFor(tokens, active: active);
    final cancel = SearchFieldNavTop.cancelColorFor(tokens, active: active);
    final textStyle = tokens.bodyRegular.copyWith(
      color: theme.colorScheme.onSurface,
    );
    const h = SearchFieldNavTop.height;

    return Row(
      children: [
        Expanded(
          child: Container(
            height: h,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: SearchFieldNavTop.pillColorFor(tokens, active: active),
              borderRadius: BorderRadius.circular(tokens.radiusPill),
            ),
            child: Row(
              children: [
                TwIcon(TwIcons.search, color: glyph, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: widget.controller,
                    focusNode: widget.focusNode,
                    autofocus: widget.autofocus,
                    textInputAction: widget.textInputAction,
                    onChanged: widget.onChanged,
                    style: textStyle,
                    maxLines: 1,
                    decoration: InputDecoration.collapsed(
                      hintText: widget.hintText,
                      hintStyle: textStyle.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
                if (widget.controller.text.isNotEmpty)
                  Semantics(
                    button: true,
                    label: l10n.clearSearch,
                    child: GestureDetector(
                      key: const Key('SearchFieldNavTopClear'),
                      behavior: HitTestBehavior.opaque,
                      onTap: widget.controller.clear,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: TwIcon(
                          TwIcons.crossCircle,
                          color: glyph,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ?widget.trailing,
              ],
            ),
          ),
        ),
        const SizedBox(width: SearchFieldNavTop.gap),
        Semantics(
          button: true,
          label: l10n.cancel,
          child: GestureDetector(
            key: const Key('SearchFieldNavTopCancel'),
            behavior: HitTestBehavior.opaque,
            onTap: widget.onCancel,
            child: SizedBox.square(
              dimension: h,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // White glyph under the knocked-out cross.
                  Container(
                    width: h * 0.5,
                    height: h * 0.5,
                    decoration: BoxDecoration(
                      color: tokens.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                  // The SVG disc has radius 11 in a 24 box.
                  OverflowBox(
                    maxWidth: h * 24 / 22,
                    maxHeight: h * 24 / 22,
                    child: TwIcon(
                      TwIcons.crossCircle,
                      color: cancel,
                      size: h * 24 / 22,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
