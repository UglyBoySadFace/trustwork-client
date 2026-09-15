import 'dart:async';

import 'package:flutter/material.dart';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/localized_exception_extension.dart';
import 'package:fluffychat/utils/platform_infos.dart';
import 'package:fluffychat/widgets/adaptive_dialogs/show_modal_action_popup.dart';
import 'package:fluffychat/widgets/adaptive_dialogs/show_ok_cancel_alert_dialog.dart';
import 'package:fluffychat/widgets/matrix.dart';

/// Asks voice/video and places a call in [room]. Shared by the chat header
/// (`ChatController.onPhoneButtonTap`) and the Calls tab.
Future<void> startVoipCall(BuildContext context, Room room) async {
  // VoIP required Android SDK 21
  if (PlatformInfos.isAndroid) {
    DeviceInfoPlugin().androidInfo.then((value) {
      if (value.version.sdkInt < 21) {
        if (!context.mounted) return;
        Navigator.pop(context);
        showOkAlertDialog(
          context: context,
          title: L10n.of(context).unsupportedAndroidVersion,
          message: L10n.of(context).unsupportedAndroidVersionLong,
          okLabel: L10n.of(context).close,
        );
      }
    });
  }
  final callType = await showModalActionPopup<CallType>(
    context: context,
    title: L10n.of(context).warning,
    message: L10n.of(context).videoCallsBetaWarning,
    cancelLabel: L10n.of(context).cancel,
    actions: [
      AdaptiveModalAction(
        label: L10n.of(context).voiceCall,
        icon: const Icon(Icons.phone_outlined),
        value: CallType.kVoice,
      ),
      AdaptiveModalAction(
        label: L10n.of(context).videoCall,
        icon: const Icon(Icons.video_call_outlined),
        value: CallType.kVideo,
      ),
    ],
  );
  if (callType == null) return;
  if (!context.mounted) return;

  final voipPlugin = Matrix.of(context).voipPlugin;
  try {
    await voipPlugin!.voip.inviteToCall(room, callType);
  } catch (e) {
    // inviteToCall can throw partway through setup (e.g. a null-check deep
    // in the SDK's addLocalStream/createOffer path) after it already set
    // voip.currentCID and stashed the half-built CallSession in voip.calls.
    // Neither gets cleared on this path — only terminate()/hangup() clear
    // them — so canHandleNewCall (currentCID == null) stays false and every
    // future incoming call is silently dropped until the app is restarted.
    // Clean up any stuck call state for this room so incoming calls keep
    // working after a failed outbound attempt.
    Logs().e('[VOIP] inviteToCall failed, cleaning up stuck call state', e);
    final voip = voipPlugin?.voip;
    if (voip != null) {
      final stuckEntries = voip.calls.entries
          .where((entry) => entry.key.roomId == room.id)
          .toList();
      for (final entry in stuckEntries) {
        voip.calls.remove(entry.key);
        if (voip.currentCID == entry.key) voip.currentCID = null;
        unawaited(entry.value.cleanUp().catchError((_) {}));
      }
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(e.toLocalizedString(context))));
  }
}
