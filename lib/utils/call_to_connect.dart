import 'package:dio/dio.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/utils/accept_contact_request.dart';
import 'package:fluffychat/utils/contact_rooms.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/utils/voip/start_voip_call.dart';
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
/// request's own room. [extraId] is set when the user dialled one of the
/// callee's Extra IDs: the callee sees why they're being called.
///
/// The middleware creates one room per pair and joins both people, so the
/// call rides the same chat as the request card, also when a text request
/// was sent before. Until the request is accepted the requester may ring there
/// but not write. Never open a DM for it: the homeserver doesn't let a
/// requester invite the target, and the two would end up with two chats.
///
/// When the callee has asked for contact themselves (the middleware answers
/// 409), calling them back accepts that request, like answering their call.
///
/// Returns a [CallToConnectOutcome] describing what happened. Throws
/// (`DioException` / other) on API or Matrix failures so each caller keeps its
/// own error handling.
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

  final room = await contactRoomForCall(
    matrix,
    mxid,
    initialMessage: initialMessage,
    extraId: extraId,
    roomSyncTimeout: roomSyncTimeout,
  );
  if (room == null) return const CallToConnectRoomUnavailable();

  // Re-check in case a call became live during the awaits above.
  if (voip.voip.currentCID != null) return const CallToConnectBusy();
  try {
    // The room isn't a direct chat until the request is accepted, so the call
    // itself has to say who it is for.
    await voip.voip.inviteToCall(room, CallType.kVoice, userId: mxid);
  } catch (_) {
    clearStuckCalls(voip.voip, room.id);
    rethrow;
  }
  return CallToConnectStarted(room.id);
}

/// The room to call [mxid] in: the one of the contact request sent here (or
/// of the one they sent me, which this accepts), or our chat when we turn out
/// to be contacts already. Null when it didn't sync in time.
Future<Room?> contactRoomForCall(
  MatrixState matrix,
  String mxid, {
  String? initialMessage,
  int? extraId,
  Duration roomSyncTimeout = const Duration(seconds: 15),
}) async {
  final client = matrix.client;
  try {
    final request = await TrustworkApiService.instance.createContactRequest(
      mxid,
      initialMessage: initialMessage == null || initialMessage.isEmpty
          ? null
          : initialMessage,
      extraId: extraId,
    );
    final accepted = request.status == 'accepted';
    if (request.matrixRoomId case final roomId?) {
      // An accepted contact's stored room may be long gone, so don't wait for
      // it as long as for a room that has just been created.
      final room = await waitForJoinedRoom(
        client,
        roomId,
        timeout: accepted ? const Duration(seconds: 3) : roomSyncTimeout,
      );
      if (room != null || !accepted) return room;
    }
    if (!accepted) return null;
    // Contacts already (the cache was stale), e.g. through a group.
    return await waitForJoinedRoom(client, await openContactChat(client, mxid));
  } on DioException catch (e) {
    if (e.response?.statusCode != 409) rethrow;
    final incoming = await TrustworkApiService.instance
        .getIncomingContactRequests();
    final request = incoming
        .where((r) => r.requester.matrixUserId == mxid)
        .firstOrNull;
    if (request == null) rethrow;
    return acceptContactRequest(
      matrix,
      requestId: request.id,
      requesterMxid: mxid,
      inCall: true,
    );
  }
}
