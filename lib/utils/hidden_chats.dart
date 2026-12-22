import 'package:matrix/matrix.dart';

import 'package:fluffychat/utils/contact_rooms.dart';
import 'package:fluffychat/utils/groups/group_room_extension.dart';

/// Account data with the chats the user hid: `{"rooms": {roomId: ts}}`, where
/// `ts` is the server time of the chat's last event when it was hidden.
const String hiddenChatsAccountDataType = 'com.trustwork.hidden_chats';

/// 1:1 chats are hidden, never left: leaving would strand the other person
/// in a room nobody reads, and writing to them again would open a second
/// chat. Groups are left as before.
bool canHideChat(Room room) =>
    room.membership == Membership.join &&
    !room.isSpace &&
    !room.isGroupRoom &&
    roomPartner(room) != null;

Map<String, int> _hiddenChats(Client client) {
  final rooms =
      client.accountData[hiddenChatsAccountDataType]?.content['rooms'];
  if (rooms is! Map) return {};
  return {
    for (final MapEntry(:key, :value) in rooms.entries)
      if (key is String && value is int) key: value,
  };
}

int _lastEventTs(Room room) =>
    room.lastEvent?.originServerTs.millisecondsSinceEpoch ?? 0;

/// Whether [room] stays out of the chat list. It comes back by itself with
/// the next message, call or card in it.
bool isChatHidden(Room room) {
  final hiddenAt = _hiddenChats(room.client)[room.id];
  return hiddenAt != null && _lastEventTs(room) <= hiddenAt;
}

/// Hides [room] from the chat list until something new happens in it. The
/// room, its history and the contact stay as they are.
Future<void> hideChat(Room room) async {
  final client = room.client;
  final hidden = _hiddenChats(client)
    // Rooms that are gone or came back don't need remembering.
    ..removeWhere((id, at) {
      final other = client.getRoomById(id);
      return other == null || _lastEventTs(other) > at;
    })
    ..[room.id] = _lastEventTs(room);
  final content = {'rooms': hidden};
  // Hidden right away; the server's copy arrives with the next sync.
  client.accountData[hiddenChatsAccountDataType] = BasicEvent(
    type: hiddenChatsAccountDataType,
    content: content,
  );
  await client.setAccountData(
    client.userID!,
    hiddenChatsAccountDataType,
    content,
  );
}
