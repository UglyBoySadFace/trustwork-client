import 'dart:async';

import 'package:matrix/matrix.dart';

import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/widgets/matrix.dart';

/// Outcome of [startCallToConnect].
sealed class CallToConnectOutcome {
  const CallToConnectOutcome();
}

/// The call was placed; navigate to [roomId].
class CallToConnectStarted extends CallToConnectOutcome {
  const CallToConnectStarted(this.roomId);
  final String roomId;
}

/// The contact request was created but its room never synced (or the server
/// could not deliver it into one), so no call could be placed. The request
/// still exists server-side.
class CallToConnectRoomUnavailable extends CallToConnectOutcome {
  const CallToConnectRoomUnavailable();
}

/// A call is already in progress; call-to-connect was not started.
class CallToConnectBusy extends CallToConnectOutcome {
  const CallToConnectBusy();
}

/// Shared call-to-connect flow of the dialpad, the new-private-chat page and
/// the user dialog: create the contact request, then place a voice call in the
/// room it was delivered to. [extraId] is set when the user dialled one of the
/// callee's Extra IDs: the callee sees why they're being called.
///
/// That room belongs to the callee; the server has both people join it, lets
/// the requester ring (but not write) before the request is accepted, and posts
/// the request card the callee-side auto-accept looks for. Inviting the callee
/// to a room of our own instead is refused by the contact gate until then.
///
/// Returns a [CallToConnectOutcome] describing what happened. Throws
/// (`DioException` / other) on API or Matrix failures so each caller keeps its
/// own error handling — notably the 409 "they already sent you a request"
/// branch.
Future<CallToConnectOutcome> startCallToConnect({
  required MatrixState matrix,
  required String mxid,
  String? initialMessage,
  int? extraId,
  Duration roomSyncTimeout = const Duration(seconds: 15),
}) async {
  final voip = matrix.voipPlugin;
  // Don't stack a second call on top of a live one. Bail before creating any
  // server-side state so a stray trigger during a call is a clean no-op.
  if (voip == null || voip.voip.currentCID != null) {
    return const CallToConnectBusy();
  }

  final client = matrix.client;
  final message = (initialMessage == null || initialMessage.isEmpty)
      ? null
      : initialMessage;
  final outgoing = await TrustworkApiService.instance.createContactRequest(
    mxid,
    initialMessage: message,
    extraId: extraId,
  );

  final deliveryRoomId = outgoing.matrixRoomId;
  final String roomId;
  if (deliveryRoomId != null) {
    roomId = deliveryRoomId;
  } else if (outgoing.status == 'accepted') {
    // Already contacts, made by joining the same group: no request was ever
    // delivered, and contacts may open a direct chat themselves. The wait for
    // it is the bounded one below.
    roomId = await client.startDirectChat(mxid, waitForSync: false);
  } else {
    return const CallToConnectRoomUnavailable();
  }
  final room = await _waitForJoinedRoom(client, roomId, roomSyncTimeout);
  if (room == null) return const CallToConnectRoomUnavailable();

  // Re-check in case a call became live during the awaits above.
  if (voip.voip.currentCID != null) return const CallToConnectBusy();
  try {
    // The room isn't a direct chat until the request is accepted, so the call
    // itself has to say who it is for.
    await voip.voip.inviteToCall(room, CallType.kVoice, userId: mxid);
  } catch (_) {
    _clearStuckCall(voip.voip, room.id);
    rethrow;
  }
  return CallToConnectStarted(room.id);
}

/// [roomId] once we are joined to it, or null after [timeout]. A delivery room
/// can show up as an invite first: the server has us invited, then joined.
Future<Room?> _waitForJoinedRoom(
  Client client,
  String roomId,
  Duration timeout,
) async {
  Room? joined() {
    final room = client.getRoomById(roomId);
    return room?.membership == Membership.join ? room : null;
  }

  return joined() ??
      await client.onSync.stream
          .map((_) => joined())
          .firstWhere((room) => room != null)
          .timeout(timeout, onTimeout: () => null);
}

/// `inviteToCall` can throw after it set `currentCID` and stored the half-built
/// session. Neither is cleared on that path, which would make every later call
/// look busy. Same cleanup as in `startVoipCall`.
void _clearStuckCall(VoIP voip, String roomId) {
  final stuck = voip.calls.entries
      .where((entry) => entry.key.roomId == roomId)
      .toList();
  for (final entry in stuck) {
    voip.calls.remove(entry.key);
    if (voip.currentCID == entry.key) voip.currentCID = null;
    unawaited(entry.value.cleanUp().catchError((_) {}));
  }
}
