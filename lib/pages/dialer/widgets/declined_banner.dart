import 'package:flutter/material.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/data_sharing/shareable_field.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';

/// Figma `WHAT IS SHARED HEAD`: the red banner of the post-call summary,
/// "Your address request was declined, so the call didn't connect."
class DeclinedBanner extends StatelessWidget {
  final List<ShareableField> fields;

  const DeclinedBanner({required this.fields, super.key});

  static const double width = 350;
  static const double minHeight = 46;
  static const double iconSize = 24;
  static const double iconGap = 15;
  static const EdgeInsets padding = EdgeInsets.symmetric(
    horizontal: 15,
    vertical: 8,
  );

  /// Lowercase names of the declined data: the category ("address", "age")
  /// when the field has one, else the field label. Deduplicated, in field
  /// order, joined as "a", "a and b" or "a, b and c".
  static String describeFields(Iterable<ShareableField> fields, L10n l10n) {
    final sorted = fields.toList()..sort((a, b) => a.index.compareTo(b.index));
    final names = <String>[];
    for (final field in sorted) {
      final name = switch (field.category) {
        ShareableCategory.address => l10n.shareCategoryAddress,
        ShareableCategory.age => l10n.shareCategoryAge,
        null => field.label(l10n),
      }.toLowerCase();
      if (!names.contains(name)) names.add(name);
    }
    if (names.length < 2) return names.join();
    return l10n.requestDeclinedFieldsPair(
      names.sublist(0, names.length - 1).join(', '),
      names.last,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final l10n = L10n.of(context);
    return ConstrainedBox(
      key: const Key('DeclinedBanner'),
      constraints: const BoxConstraints(maxWidth: width, minHeight: minHeight),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: tokens.declineWindowFill,
          border: Border.all(color: tokens.declineWindowStroke),
          borderRadius: BorderRadius.circular(tokens.radiusCard),
        ),
        child: Padding(
          padding: padding,
          child: Row(
            children: [
              TwIcon(
                TwIcons.crossCircle,
                size: iconSize,
                color: tokens.decline,
              ),
              const SizedBox(width: iconGap),
              Expanded(
                child: Text(
                  '${l10n.requestDeclinedFields(describeFields(fields, l10n))}'
                  '\n${l10n.callNotConnected}',
                  style: tokens.nameList.copyWith(
                    fontWeight: FontWeight.w500,
                    color: tokens.decline,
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
