import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/widgets/trustwork/trustwork_fab.dart';

/// The chat list "new chat" button.
class StartChatFab extends StatelessWidget {
  const StartChatFab({super.key});

  @override
  Widget build(BuildContext context) => TrustworkFab(
    icon: Icons.add_comment_outlined,
    tooltip: L10n.of(context).newChat,
    onPressed: () => context.go('/rooms/newprivatechat'),
  );
}
