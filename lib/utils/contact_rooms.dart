import 'package:matrix/matrix.dart';

import 'package:fluffychat/utils/contact_request_room_title.dart';
import 'package:fluffychat/utils/groups/group_room_extension.dart';

/// Who is on the other side of the 1:1 [room], or null for groups, spaces
/// and rooms that don't have exactly one other person.
///
/// `m.direct` alone isn't enough: the middleware creates contact-request
/// rooms, so neither side has them in `m.direct` until the request is
/// accepted. The request card names both people; member state is last
/// because it may not be loaded.
String? roomPartner(Room room) {
  final direct = room.directChatMatrixID;
  if (direct != null) return direct;
  if (room.isSpace || room.isGroupRoom) return null;
  final myId = room.client.userID;
  final request = latestContactRequestEvent(room);
  if (request != null) {
    final requester =
        request.content.tryGet<String>('requester_matrix_id') ??
        request.senderId;
    final other = requester == myId
        ? request.content.tryGet<String>('target_matrix_id')
        : requester;
    if (other != null && other.isNotEmpty) return other;
  }
  final others = room
      .getParticipants()
      .map((user) => user.id)
      .where((id) => id != myId)
      .toSet();
  if (others.length == 1) return others.single;
  final heroes = room.summary.mHeroes;
  final count =
      (room.summary.mJoinedMemberCount ?? 0) +
      (room.summary.mInvitedMemberCount ?? 0);
  return others.isEmpty && heroes?.length == 1 && count <= 2
      ? heroes!.single
      : null;
}

/// The 1:1 room I share with [mxid], whether or not it is in `m.direct`.
///
/// Use this before starting a chat or a call: `Client.startDirectChat` only
/// looks at `m.direct` and would open a second chat with the same person.
Room? findContactRoom(Client client, String mxid) {
  final direct = client.getRoomById(client.getDirectChatFromUserId(mxid) ?? '');
  if (direct != null && direct.membership == Membership.join) return direct;
  return client.rooms
          .where(
            (room) =>
                room.membership == Membership.join && roomPartner(room) == mxid,
          )
          .firstOrNull ??
      direct;
}

/// The room [roomId] once I am in it; null when it doesn't sync in time.
Future<Room?> waitForJoinedRoom(
  Client client,
  String roomId, {
  Duration timeout = const Duration(seconds: 10),
}) async {
  Room? joined() {
    final room = client.getRoomById(roomId);
    return room?.membership == Membership.join ? room : null;
  }

  if (joined() case final room?) return room;
  await client
      .waitForRoomInSync(roomId, join: true)
      .timeout(timeout)
      .then<void>((_) {}, onError: (_) {});
  return joined();
}

/// Opens the 1:1 chat with the contact [mxid]: the one that exists, else a
/// new one. Returns its room id.
Future<String> openContactChat(Client client, String mxid) async {
  final room = findContactRoom(client, mxid);
  if (room == null || room.membership != Membership.join) {
    return client.startDirectChat(mxid);
  }
  if (!room.isDirectChat) await room.addToDirectChat(mxid);
  return room.id;
}

/// Where to go when [mxid] has already sent me a contact request (the
/// middleware answers 409 to mine): their request's chat, which offers
/// Accept in place of the composer, else the list of requests.
String incomingRequestLocation(Client client, String mxid) {
  final room = findContactRoom(client, mxid);
  return room == null ? '/rooms/contacts/requests' : '/rooms/${room.id}';
}
