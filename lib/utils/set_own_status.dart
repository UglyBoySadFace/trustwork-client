import 'package:flutter/material.dart';

import 'package:matrix/matrix.dart';

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/widgets/adaptive_dialogs/show_text_input_dialog.dart';
import 'package:fluffychat/widgets/future_loading_dialog.dart';
import 'package:fluffychat/widgets/matrix.dart';

/// Asks for the user's status text and publishes it as their presence
/// message. Shared by the chat list menu and My Info.
Future<void> setOwnStatus(BuildContext context) async {
  final client = Matrix.of(context).client;
  final currentPresence = await client.fetchCurrentPresence(client.userID!);
  if (!context.mounted) return;
  final input = await showTextInputDialog(
    useRootNavigator: false,
    context: context,
    title: L10n.of(context).setStatus,
    message: L10n.of(context).leaveEmptyToClearStatus,
    okLabel: L10n.of(context).ok,
    cancelLabel: L10n.of(context).cancel,
    hintText: L10n.of(context).statusExampleMessage,
    maxLines: 6,
    minLines: 1,
    maxLength: 255,
    initialText: currentPresence.statusMsg,
  );
  if (input == null || !context.mounted) return;
  await showFutureLoadingDialog(
    context: context,
    future: () => client.setPresence(
      client.userID!,
      PresenceType.online,
      statusMsg: input,
    ),
  );
}
