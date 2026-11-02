import 'package:flutter/material.dart';

import 'package:fluffychat/l10n/l10n.dart';

/// Generic answer for entries that exist in the menus but aren't built yet.
void showWorkInProgress(BuildContext context) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(content: Text(L10n.of(context).featureInFullVersion)),
  );
}
