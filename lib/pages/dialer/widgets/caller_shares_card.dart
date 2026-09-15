import 'package:flutter/material.dart';

import 'package:api_client/api_client.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/data_sharing/shareable_field.dart';

/// "CONTACT SHARES WITH YOU" on the incoming call (Dark-2 `Share info`): a
/// ruled head and one centred `label — value` line per shared field. Builds
/// nothing when the caller shared nothing.
class CallerSharesCard extends StatelessWidget {
  final SharedData data;

  const CallerSharesCard({required this.data, super.key});

  /// Age first, then address from least to most detailed (design order:
  /// "age — 47", "city — Smíchov"). Country is left out: `CallerHeader`
  /// shows it under the Trustwork ID.
  static const List<ShareableField> order = [
    ShareableField.fullAge,
    ShareableField.decadeOfAge,
    ShareableField.isAdult,
    ShareableField.state,
    ShareableField.street,
    ShareableField.streetFull,
    ShareableField.nationalities,
  ];

  static const double headHeight = 17;
  static const double headToRows = 7;
  static const double rowHeight = 22;
  static const double headLineGap = 14;

  static Color headColorFor(TrustworkTokens tokens, Brightness brightness) =>
      brightness == Brightness.dark
      ? tokens.neutralLight
      : tokens.onSurfaceStrong;

  static Color ruleColorFor(TrustworkTokens tokens, Brightness brightness) =>
      brightness == Brightness.dark
      ? tokens.neutralLight.withValues(alpha: 0.3)
      : tokens.onSurfaceStrong;

  static List<(ShareableField, String)> rowsFor(SharedData data, L10n l10n) => [
    for (final f in order)
      if (f.formatValue(data, l10n) case final value? when value.isNotEmpty)
        (f, value),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final rows = rowsFor(data, l10n);
    if (rows.isEmpty) return const SizedBox.shrink();
    final tokens = TrustworkTokens.of(context);
    final brightness = Theme.of(context).brightness;
    final rule = Expanded(
      child: Divider(height: 1, color: ruleColorFor(tokens, brightness)),
    );
    return Column(
      key: const Key('CallerSharesCard'),
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: headHeight,
          child: Row(
            children: [
              rule,
              const SizedBox(width: headLineGap),
              Text(
                l10n.contactSharesWithYou,
                style: tokens.btnNamesTxt.copyWith(
                  color: headColorFor(tokens, brightness),
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(width: headLineGap),
              rule,
            ],
          ),
        ),
        const SizedBox(height: headToRows),
        for (final (field, value) in rows)
          SizedBox(
            height: rowHeight,
            child: Center(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '${field.label(l10n).toLowerCase()} — ',
                      style: TextStyle(color: tokens.infoIconBlue),
                    ),
                    TextSpan(
                      text: value,
                      style: TextStyle(color: tokens.onSurfaceStrong),
                    ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: tokens.nameList,
              ),
            ),
          ),
      ],
    );
  }
}
