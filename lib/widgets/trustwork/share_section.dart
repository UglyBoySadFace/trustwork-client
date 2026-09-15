import 'package:flutter/material.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/data_sharing/shareable_field.dart';
import 'package:fluffychat/widgets/trustwork/setting_switch.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';

/// Figma `Infoshare_on`: a share row with a caps label (optional small
/// suffix such as "(mandatory)"), an optional value line and a
/// [SettingSwitch].
///
/// [locked] shows the switch on and ignores taps. [busy] disables the switch.
class InfoshareOn extends StatelessWidget {
  final String label;
  final String? labelSuffix;
  final String? value;
  final bool on;
  final ValueChanged<bool>? onChanged;
  final bool locked;
  final bool busy;

  const InfoshareOn({
    required this.label,
    this.labelSuffix,
    this.value,
    required this.on,
    this.onChanged,
    this.locked = false,
    this.busy = false,
    super.key,
  });

  static const double minHeight = 52;
  static const EdgeInsets padding = EdgeInsets.fromLTRB(8, 12, 8, 12);

  static Color labelColorFor(TrustworkTokens tokens) => tokens.onSurfaceStrong;

  static Color valueColorFor(TrustworkTokens tokens) => tokens.infoIconBlue;

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final labelStyle = tokens.nameList.copyWith(color: labelColorFor(tokens));
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: minHeight),
      child: Padding(
        padding: padding,
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      text: label.toUpperCase(),
                      children: [
                        if (labelSuffix != null)
                          TextSpan(
                            text: ' $labelSuffix',
                            style: tokens.btnNamesTxt.copyWith(
                              color: labelColorFor(tokens),
                            ),
                          ),
                      ],
                    ),
                    style: labelStyle,
                  ),
                  if (value != null)
                    Text(
                      value!,
                      style: tokens.btnNamesTxt.copyWith(
                        color: valueColorFor(tokens),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            SettingSwitch(
              value: on,
              locked: locked,
              onChanged: busy ? null : onChanged,
            ),
          ],
        ),
      ),
    );
  }
}

/// Figma `Share_section_line`: an [InfoshareOn] with a bottom divider.
class ShareSectionLine extends StatelessWidget {
  final InfoshareOn row;
  final bool showDivider;

  const ShareSectionLine({
    required this.row,
    this.showDivider = true,
    super.key,
  });

  static const double dividerAlpha = 0.5;

  /// The design's raw fills put the line in Motif Blue (the `Neutral_Dark2`
  /// stroke belongs to the off switch).
  static Color dividerColorFor(TrustworkTokens tokens) =>
      tokens.motifBlue.withValues(alpha: dividerAlpha);

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: showDivider
            ? Border(bottom: BorderSide(color: dividerColorFor(tokens)))
            : null,
      ),
      child: row,
    );
  }
}

/// Data for one row of a [ShareSection].
class ShareSectionEntry {
  final String label;
  final String? labelSuffix;
  final String? value;
  final bool on;
  final ValueChanged<bool>? onChanged;
  final bool locked;
  final bool busy;

  const ShareSectionEntry({
    required this.label,
    this.labelSuffix,
    this.value,
    required this.on,
    this.onChanged,
    this.locked = false,
    this.busy = false,
  });
}

enum ShareSectionTone { info, decline }

/// Figma `SHARE_section`: category header (icon + title), a card of
/// [ShareSectionLine]s and an optional [footer] below the card.
class ShareSection extends StatelessWidget {
  final ShareableCategory category;
  final List<ShareSectionEntry> entries;
  final Widget? footer;
  final ShareSectionTone tone;

  /// Overrides the category title (e.g. the call-consent headline).
  final String? title;

  const ShareSection({
    required this.category,
    required this.entries,
    this.footer,
    this.tone = ShareSectionTone.info,
    this.title,
    super.key,
  });

  static const double headerIconSize = 28;
  static const double headerGap = 10;
  static const double spacing = 12;
  static const EdgeInsets cardPadding = EdgeInsets.fromLTRB(13, 0, 13, 22);
  static const double strokeAlpha = 0.5;

  static TwIconData iconFor(ShareableCategory category) => switch (category) {
    ShareableCategory.address => TwIcons.address,
    ShareableCategory.age => TwIcons.age,
  };

  static String titleFor(ShareableCategory category, L10n l10n) =>
      switch (category) {
        ShareableCategory.address => l10n.shareCategoryAddress,
        ShareableCategory.age => l10n.shareCategoryAge,
      };

  static Color fillFor(TrustworkTokens tokens, ShareSectionTone tone) =>
      switch (tone) {
        ShareSectionTone.info => tokens.infoWindow,
        ShareSectionTone.decline => tokens.declineWindowFill,
      };

  static Color strokeFor(TrustworkTokens tokens, ShareSectionTone tone) =>
      switch (tone) {
        ShareSectionTone.info => tokens.motifBlue.withValues(
          alpha: strokeAlpha,
        ),
        ShareSectionTone.decline => tokens.declineWindowStroke,
      };

  /// Builds the rows for [category] from [ShareableField]s. Mandatory fields
  /// are locked on with the country placeholder; other rows get no value
  /// (decision B3: own values aren't on `GET /me` yet).
  static List<ShareSectionEntry> entriesFor(
    ShareableCategory category,
    L10n l10n, {
    required bool Function(ShareableField field) isOn,
    void Function(ShareableField field, bool value)? onChanged,
    bool busy = false,
  }) => [
    for (final field in category.fields)
      ShareSectionEntry(
        label: field.label(l10n),
        labelSuffix: field.isMandatory ? l10n.shareSectionMandatory : null,
        // TODO(design-B3): replace with own country from GET /me
        value: field == ShareableField.country
            ? '\u{1F1E8}\u{1F1FF} ${l10n.countryPlaceholderCzechRepublic}'
            : null,
        on: field.isMandatory || isOn(field),
        locked: field.isMandatory,
        busy: busy,
        onChanged: onChanged == null ? null : (v) => onChanged(field, v),
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final titleText = title ?? titleFor(category, L10n.of(context));
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            TwIcon(
              iconFor(category),
              color: tokens.infoIconBlue,
              size: headerIconSize,
            ),
            const SizedBox(width: headerGap),
            Expanded(
              child: Text(
                titleText.toUpperCase(),
                style: tokens.nameList.copyWith(color: tokens.infoIconBlue),
              ),
            ),
          ],
        ),
        const SizedBox(height: spacing),
        DecoratedBox(
          decoration: BoxDecoration(
            color: fillFor(tokens, tone),
            border: Border.all(color: strokeFor(tokens, tone)),
            borderRadius: BorderRadius.circular(tokens.radiusCard),
          ),
          child: Padding(
            padding: cardPadding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final e in entries)
                  ShareSectionLine(
                    row: InfoshareOn(
                      label: e.label,
                      labelSuffix: e.labelSuffix,
                      value: e.value,
                      on: e.on,
                      onChanged: e.onChanged,
                      locked: e.locked,
                      busy: e.busy,
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (footer != null) ...[const SizedBox(height: spacing), footer!],
      ],
    );
  }
}
