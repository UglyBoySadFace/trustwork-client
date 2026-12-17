import 'package:matrix/matrix.dart';

import '../test_client.dart';

const callPeer = '@bob:example.invalid';

var _events = 0;

/// A logged-in client whose own sync loop is idle, with one room for calls.
Future<(Client, Room)> prepareCallClient() async {
  final client = await prepareTestClient(loggedIn: true);
  while (client.prevBatch == null) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  await client.abortSync();
  return (client, client.rooms.first);
}

/// An `m.call.*` event of [callId] as the server sends it. [age] is how long
/// ago the caller sent it.
MatrixEvent callEvent(
  String type,
  String callId, {
  Duration age = Duration.zero,
  String sender = callPeer,
  Map<String, Object?> content = const {},
}) => MatrixEvent(
  type: type,
  senderId: sender,
  eventId: '\$call${_events++}',
  originServerTs: DateTime.now().subtract(age),
  unsigned: {'age': age.inMilliseconds},
  content: {
    'call_id': callId,
    'party_id': 'PEER',
    'version': '1',
    if (type == EventTypes.CallInvite) ...{
      'lifetime': 60000,
      'offer': {'type': 'offer', 'sdp': 'v=0'},
    },
    ...content,
  },
);

/// Delivers [events] in one sync response.
Future<void> receive(Room room, List<MatrixEvent> events) =>
    room.client.handleSync(
      SyncUpdate(
        nextBatch: 'batch${_events++}',
        rooms: RoomsUpdate(
          join: {
            room.id: JoinedRoomUpdate(timeline: TimelineUpdate(events: events)),
          },
        ),
      ),
    );
