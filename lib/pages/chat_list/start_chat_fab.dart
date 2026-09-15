import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/widgets/trustwork/chat_start.dart';

/// The chat list "Message" button (Figma `Chat_start`, green, captioned).
class StartChatFab extends StatelessWidget {
  const StartChatFab({super.key});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: L10n.of(context).newChat,
      child: ChatStart(
        tone: ChatStartTone.green,
        caption: true,
        onPressed: () => context.go('/rooms/newprivatechat'),
      ),
    );
  }
}
