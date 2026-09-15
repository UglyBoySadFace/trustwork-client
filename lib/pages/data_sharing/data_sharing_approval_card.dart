import 'package:flutter/material.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/data_sharing/shareable_field.dart';
import 'package:fluffychat/widgets/trustwork/setting_switch.dart';
import 'package:fluffychat/widgets/trustwork/share_section.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';

/// One consent-card row: every requested field of one [category] (or a
/// single uncategorized field), labelled by its most specific field.
@immutable
class ApprovalCardRow {
  /// Null for fields without a share section (nationalities).
  final ShareableCategory? category;

  /// Requested fields of this row, least to most detailed.
  final List<ShareableField> fields;

  const ApprovalCardRow({required this.category, required this.fields});

  /// The most specific requested field ("Full address").
  ShareableField get top => fields.last;

  String get id => category?.name ?? top.wireId;
}

/// Figma `SHARE_section` on the call screen (Dark-3 / Light-4): "The other
/// side wants to know more to connect with you", one switch row per
/// requested category, "Provide & continue" and "Decline & end call".
///
/// A plain, non-modal widget: the host decides where it lives (inline on the
/// dialer, in a sheet for the chat bubble) and removes it when the request is
/// resolved. [onShare] returns `null` on success (the card stays busy until
/// the host removes it) or an error message that is shown on the card.
class DataSharingApprovalCard extends StatefulWidget {
  final List<ShareableField> fields;

  /// Per-field initial values (sharing preferences). A row starts on when
  /// every requested field in it is on.
  final Map<ShareableField, bool> defaults;
  final Future<String?> Function(Set<ShareableField> selected) onShare;
  final Future<void> Function() onDecline;

  /// Defaults to "Decline & end call".
  final String? declineLabel;

  const DataSharingApprovalCard({
    required this.fields,
    required this.defaults,
    required this.onShare,
    required this.onDecline,
    this.declineLabel,
    super.key,
  });

  /// Extra space above the card on the call screen, on top of
  /// `CallScreenLayout.sectionGap` (Dark-3: card top at y 294).
  static const double callScreenTopGap = 52;

  // Dark-3 frame metrics (card 350 wide).
  static const double width = 350;
  static const EdgeInsets padding = EdgeInsets.fromLTRB(30, 16, 30, 20);
  static const double headerToDivider = 6;
  static const double rowHeight = 52;
  static const double rowIconSize = 20;
  static const double rowsToButtons = 40;
  static const double buttonGap = 19;
  static const double provideWidth = 186;
  static const double declineWidth = 181;
  static const double buttonHeight = 42;
  static const double buttonAlpha = 0.6;
  static const double declineFillAlpha = 0.2;

  /// Groups [fields] into rows: address, age, then uncategorized fields.
  static List<ApprovalCardRow> rowsFor(Iterable<ShareableField> fields) {
    final requested = fields.toSet();
    return [
      for (final category in ShareableCategory.values)
        if (category.fields.where(requested.contains).toList()
            case final inCategory when inCategory.isNotEmpty)
          ApprovalCardRow(category: category, fields: inCategory),
      for (final field in ShareableField.values)
        if (field.category == null && requested.contains(field))
          ApprovalCardRow(category: null, fields: [field]),
    ];
  }

  static Color headlineColorFor(TrustworkTokens tokens, Brightness b) =>
      b == Brightness.dark ? tokens.white : tokens.motifBlue;

  static Color declineLabelColorFor(TrustworkTokens tokens, Brightness b) =>
      b == Brightness.dark ? tokens.white : tokens.decline;

  @override
  State<DataSharingApprovalCard> createState() =>
      _DataSharingApprovalCardState();
}

class _DataSharingApprovalCardState extends State<DataSharingApprovalCard> {
  late final List<ApprovalCardRow> _rows = DataSharingApprovalCard.rowsFor(
    widget.fields,
  );
  late final Map<String, bool> _on = {
    for (final row in _rows)
      row.id: row.fields.every((f) => widget.defaults[f] ?? false),
  };
  bool _busy = false;
  bool _declineHot = false;
  String? _errorMessage;

  Set<ShareableField> _selectedFields() => {
    for (final row in _rows)
      if (_on[row.id] ?? false) ...row.fields,
  };

  Future<void> _share() async {
    setState(() {
      _busy = true;
      _errorMessage = null;
    });
    final error = await widget.onShare(_selectedFields());
    if (!mounted || error == null) return;
    setState(() {
      _busy = false;
      _errorMessage = error;
    });
  }

  Future<void> _decline() async {
    setState(() => _busy = true);
    await widget.onDecline();
  }

  void _setDeclineHot(bool hot) {
    if (_declineHot == hot) return;
    setState(() => _declineHot = hot);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final tokens = TrustworkTokens.of(context);
    final brightness = Theme.of(context).brightness;
    final tone = _declineHot ? ShareSectionTone.decline : ShareSectionTone.info;
    final headlineStyle = tokens.nameList.copyWith(
      fontWeight: FontWeight.w800,
      letterSpacing: 1.1,
      height: 1.3,
    );
    final canShare = !_busy && _selectedFields().isNotEmpty;

    return ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: DataSharingApprovalCard.width,
      ),
      child: AnimatedContainer(
        duration: kThemeChangeDuration,
        width: double.infinity,
        padding: DataSharingApprovalCard.padding,
        decoration: BoxDecoration(
          color: ShareSection.fillFor(tokens, tone),
          border: Border.all(color: ShareSection.strokeFor(tokens, tone)),
          borderRadius: BorderRadius.circular(tokens.radiusCard),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: l10n.otherSideWantsToKnowMore.toUpperCase(),
                    style: TextStyle(
                      color: DataSharingApprovalCard.headlineColorFor(
                        tokens,
                        brightness,
                      ),
                    ),
                  ),
                  const TextSpan(text: '\n'),
                  TextSpan(
                    text: l10n.toConnectWithYou.toUpperCase(),
                    style: TextStyle(
                      color: tokens.motifBlue,
                      fontWeight: _declineHot
                          ? FontWeight.w800
                          : FontWeight.w500,
                    ),
                  ),
                ],
              ),
              textAlign: TextAlign.center,
              style: headlineStyle,
            ),
            const SizedBox(height: DataSharingApprovalCard.headerToDivider),
            Divider(height: 1, thickness: 1, color: tokens.motifBlue),
            for (final row in _rows)
              _ApprovalRow(
                key: ValueKey('DataSharingApprovalCardRow-${row.id}'),
                row: row,
                on: _on[row.id] ?? false,
                onChanged: _busy
                    ? null
                    : (v) => setState(() => _on[row.id] = v),
              ),
            if (_errorMessage case final error?)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  error,
                  textAlign: TextAlign.center,
                  style: tokens.btnNamesTxt.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ),
            const SizedBox(height: DataSharingApprovalCard.rowsToButtons),
            Center(
              child: _ConsentPill(
                key: const Key('DataSharingApprovalCardProvide'),
                width: DataSharingApprovalCard.provideWidth,
                fill: canShare
                    ? tokens.accept.withValues(
                        alpha: DataSharingApprovalCard.buttonAlpha,
                      )
                    : tokens.neutralLight,
                stroke: tokens.white.withValues(alpha: 0.2),
                icon: _busy
                    ? SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: tokens.white,
                        ),
                      )
                    : TwIcon(TwIcons.trustworkShield, color: tokens.white),
                label: l10n.provideAndContinue,
                labelColor: tokens.white,
                onPressed: canShare ? _share : null,
              ),
            ),
            const SizedBox(height: DataSharingApprovalCard.buttonGap),
            Center(
              child: _ConsentPill(
                key: const Key('DataSharingApprovalCardDecline'),
                width: DataSharingApprovalCard.declineWidth,
                fill: tokens.decline.withValues(
                  alpha: DataSharingApprovalCard.declineFillAlpha,
                ),
                stroke: tokens.decline,
                icon: TwIcon(TwIcons.handsetDecline, color: tokens.decline),
                label: widget.declineLabel ?? l10n.declineAndEndCall,
                labelColor: DataSharingApprovalCard.declineLabelColorFor(
                  tokens,
                  brightness,
                ),
                onPressed: _busy ? null : _decline,
                onHot: _setDeclineHot,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ApprovalRow extends StatelessWidget {
  final ApprovalCardRow row;
  final bool on;
  final ValueChanged<bool>? onChanged;

  const _ApprovalRow({
    required this.row,
    required this.on,
    required this.onChanged,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final tokens = TrustworkTokens.of(context);
    final category = row.category;
    final top = row.top;
    return Container(
      height: DataSharingApprovalCard.rowHeight,
      padding: const EdgeInsets.only(left: 3),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: ShareSectionLine.dividerColorFor(tokens)),
        ),
      ),
      child: Row(
        children: [
          SizedBox.square(
            dimension: DataSharingApprovalCard.rowIconSize,
            child: category == null
                ? null
                : TwIcon(
                    ShareSection.iconFor(category),
                    color: tokens.infoIconBlue,
                    size: DataSharingApprovalCard.rowIconSize,
                  ),
          ),
          const SizedBox(width: 8),
          Text(
            category == null
                ? top.label(l10n)
                : ShareSection.titleFor(category, l10n),
            style: tokens.nameList.copyWith(color: tokens.infoIconBlue),
          ),
          Expanded(
            child: Text(
              l10n.consentFieldSensitivity(
                top.consentLabel(l10n),
                top.sensitivity.label(l10n),
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: tokens.btnNamesTxt.copyWith(
                color: tokens.onSurfaceStrong,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.0,
              ),
            ),
          ),
          SizedBox(
            width: 44,
            height: 30,
            child: FittedBox(
              child: SettingSwitch(value: on, onChanged: onChanged),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pill button of the consent card (the design's green / red-outlined pills;
/// `BASIC_Button` is blue-only).
class _ConsentPill extends StatelessWidget {
  final double width;
  final Color fill;
  final Color stroke;
  final Widget icon;
  final String label;
  final Color labelColor;
  final VoidCallback? onPressed;
  final ValueChanged<bool>? onHot;

  const _ConsentPill({
    required this.width,
    required this.fill,
    required this.stroke,
    required this.icon,
    required this.label,
    required this.labelColor,
    required this.onPressed,
    this.onHot,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: Material(
        color: fill,
        shape: StadiumBorder(side: BorderSide(color: stroke)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          onHighlightChanged: onHot,
          onHover: onHot,
          child: SizedBox(
            width: width,
            height: DataSharingApprovalCard.buttonHeight,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconTheme.merge(
                    data: const IconThemeData(size: 22),
                    child: icon,
                  ),
                  const SizedBox(width: 14),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tokens.nameList.copyWith(color: labelColor),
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
