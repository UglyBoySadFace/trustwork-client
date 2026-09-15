import 'package:flutter/material.dart';

import 'package:fluffychat/widgets/trustwork/contact_list_row.dart';

/// Figma `ActionType_shortinfo_combo`: a RECENTS row naming the kind of
/// interaction ("Direct message", "Missed call"...) with a one-line preview
/// and a time label. Same layout as [ContactListRow].
class ActionTypeShortinfoCombo extends StatelessWidget {
  final Widget avatar;

  /// e.g. Direct message | Group chat | Missed call | Outgoing call |
  /// Incoming call (localized by the caller).
  final String actionType;
  final String preview;
  final String timeLabel;
  final VoidCallback? onTap;

  const ActionTypeShortinfoCombo({
    required this.avatar,
    required this.actionType,
    required this.preview,
    required this.timeLabel,
    this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) => ContactListRow(
    avatar: avatar,
    name: actionType,
    preview: preview,
    previewMaxLines: 1,
    dateLabel: timeLabel,
    onTap: onTap,
  );
}
