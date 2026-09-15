import 'package:flutter/material.dart';

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/widgets/trustwork/call_button.dart';

/// Figma `decline/answer` (dark) and `Light:decline/answer`: a refuse and an
/// accept [CallButton] at either end. [middle] holds extra actions (decline
/// with message, request info) between them. Light/dark come from the theme.
class DeclineAnswer extends StatelessWidget {
  final VoidCallback? onDecline;
  final VoidCallback? onAnswer;
  final List<Widget> middle;

  const DeclineAnswer({
    required this.onDecline,
    required this.onAnswer,
    this.middle = const [],
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CallButton(
          kind: CallButtonKind.refuse,
          caption: l10n.decline,
          onPressed: onDecline,
        ),
        ...middle,
        CallButton(
          kind: CallButtonKind.accept,
          caption: l10n.accept,
          onPressed: onAnswer,
        ),
      ],
    );
  }
}
