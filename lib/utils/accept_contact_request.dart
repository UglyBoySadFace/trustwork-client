import 'dart:async';

import 'package:matrix/matrix.dart';

import 'package:fluffychat/utils/contact_rooms.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/widgets/matrix.dart';

/// Posted by whoever accepted a contact request into its room: the
/// requester's app refreshes its contacts on it, and their phone gets a push.
const String contactAcceptedEventType = 'com.trustwork.contact_accepted';

/// Set on the event when the request was accepted by answering (or placing)
/// a call. The two are talking already, so nothing notifies about it.
const String contactAcceptedInCallKey = 'in_call';

/// Accepts the incoming contact request [requestId] from [requesterMxid] and
/// does what has to follow, no matter where in the app it was accepted: my
/// contacts are refreshed, the request's room becomes our 1:1 chat and the
/// requester learns about it.
///
/// Throws when the middleware refuses. Everything after that is best-effort
/// and not waited for, so the UI can show the accept right away. Returns the
/// chat, if it is known by now.
Future<Room?> acceptContactRequest(
  MatrixState matrix, {
  required int requestId,
  required String requesterMxid,
  Room? room,
  bool inCall = false,
}) async {
  final client = matrix.client;
  await TrustworkApiService.instance.acceptContactRequest(requestId);
  unawaited(matrix.refreshIncomingRequestCount());
  final chat = room ?? findContactRoom(client, requesterMxid);
  if (chat != null) {
    unawaited(_announce(chat, requestId, requesterMxid, inCall: inCall));
  }
  unawaited(
    matrix.contactsCache.refresh(matrix.store).catchError((Object e) {
      Logs().w('[CONTACTS] refresh after accepting a request failed: $e');
    }),
  );
  return chat;
}

Future<void> _announce(
  Room room,
  int requestId,
  String requesterMxid, {
  required bool inCall,
}) async {
  try {
    if (!room.isDirectChat) await room.addToDirectChat(requesterMxid);
  } catch (e) {
    Logs().w('[CONTACTS] marking ${room.id} as a direct chat failed: $e');
  }
  try {
    await room.sendEvent({
      'request_id': requestId,
      if (inCall) contactAcceptedInCallKey: true,
    }, type: contactAcceptedEventType);
  } catch (e) {
    Logs().w('[CONTACTS] telling $requesterMxid about the accept failed: $e');
  }
}
