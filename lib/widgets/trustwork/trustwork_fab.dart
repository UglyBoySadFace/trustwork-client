import 'package:flutter/material.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';

/// The "new chat" / "new call" button of the Chats and Calls tabs: a
/// standard 56dp floating button like in WhatsApp or Signal, so it's easy to
/// find and hit.
class TrustworkFab extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  const TrustworkFab({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    super.key,
  });

  static const double iconSize = 26;

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    return FloatingActionButton(
      heroTag: tooltip,
      tooltip: tooltip,
      backgroundColor: tokens.accept,
      foregroundColor: tokens.white,
      onPressed: onPressed,
      child: Icon(icon, size: iconSize),
    );
  }
}
