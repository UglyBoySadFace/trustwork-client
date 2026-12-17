import 'dart:async';

import 'package:flutter/material.dart';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/contact_request_room_title.dart';
import 'package:fluffychat/utils/localized_exception_extension.dart';
import 'package:fluffychat/utils/platform_infos.dart';
import 'package:fluffychat/widgets/adaptive_dialogs/show_modal_action_popup.dart';
import 'package:fluffychat/widgets/adaptive_dialogs/show_ok_cancel_alert_dialog.dart';
import 'package:fluffychat/widgets/matrix.dart';

bool _startingCall = false;

/// Asks voice/video and places a call in [room]. Shared by the chat header
/// (`ChatController.onPhoneButtonTap`) and the Calls tab.
///
/// Only one call at a time: the SDK would let a second one take over and leave
/// the first running with an open microphone and no screen.
Future<void> startVoipCall(BuildContext context, Room room) async {
  // A double tap. The SDK reports a call as current only some time after it
  // was asked to place it.
  if (_startingCall) return;
  _startingCall = true;
  try {
    await _startVoipCall(context, room);
  } finally {
    _startingCall = false;
  }
}

bool _isInCall(BuildContext context) {
  if (Matrix.of(context).voipPlugin?.voip.currentCID == null) return false;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(L10n.of(context).alreadyInACall)),
  );
  return true;
}

Future<void> _startVoipCall(BuildContext context, Room room) async {
  if (_isInCall(context)) return;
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
  // A call may have come in while the user was choosing.
  if (_isInCall(context)) return;

  final voipPlugin = Matrix.of(context).voipPlugin;
  final request = latestContactRequestEvent(room);
  try {
    await voipPlugin!.voip.inviteToCall(
      room,
      callType,
      // Without it, anyone in the room could answer. The room of a contact
      // request isn't a direct chat until the request is accepted.
      userId:
          room.directChatMatrixID ??
          (request == null ? null : contactRequestPeer(request)),
    );
  } catch (e) {
    Logs().e('[VOIP] inviteToCall failed, cleaning up stuck call state', e);
    if (voipPlugin != null) clearStuckCalls(voipPlugin.voip, room.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(e.toLocalizedString(context))));
  }
}

/// Cleans up after a failed `inviteToCall` in the room [roomId].
///
/// It can throw partway through setup (e.g. a null-check deep in the SDK's
/// addLocalStream/createOffer path) after it already set `voip.currentCID` and
/// stashed the half-built CallSession in `voip.calls`. Neither gets cleared on
/// this path — only terminate()/hangup() clear them — so canHandleNewCall
/// (currentCID == null) stays false and every future incoming call is silently
/// dropped until the app is restarted.
void clearStuckCalls(VoIP voip, String roomId) {
  final stuckEntries = voip.calls.entries
      // Their own call may have come in at the same time.
      .where((entry) => entry.key.roomId == roomId && entry.value.isOutgoing)
      .toList();
  for (final entry in stuckEntries) {
    voip.calls.remove(entry.key);
    if (voip.currentCID == entry.key) voip.currentCID = null;
    unawaited(entry.value.cleanUp().catchError((_) {}));
  }
}
