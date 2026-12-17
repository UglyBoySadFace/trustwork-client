import 'dart:convert';

import 'package:flutter/services.dart';

import 'package:flutter_callkit_incoming/entities/entities.dart' as fci;
import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';

import '../test_client.dart';

const callPeer = '@bob:example.invalid';

var _events = 0;

// The fake server accepts every event in this room.
const _roomId = '!1234:fakeServer.notExisting';

/// A logged-in client whose own sync loop is idle, with one room for calls.
Future<(Client, Room)> prepareCallClient() async {
  final client = await prepareTestClient(loggedIn: true);
  while (client.prevBatch == null) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  await client.abortSync();
  await _receive(client, _roomId, []);
  return (client, client.getRoomById(_roomId)!);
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
    _receive(room.client, room.id, events);

Future<void> _receive(Client client, String roomId, List<MatrixEvent> events) =>
    client.handleSync(
      SyncUpdate(
        nextBatch: 'batch${_events++}',
        rooms: RoomsUpdate(
          join: {
            roomId: JoinedRoomUpdate(timeline: TimelineUpdate(events: events)),
          },
        ),
      ),
    );

/// Whether the sync loop runs, seen from the requests to the server.
Future<bool> isSyncing() async {
  // One more request may come after the SDK's retry delay of 3 seconds.
  await Future<void>.delayed(const Duration(seconds: 4));
  FakeMatrixApi.calledEndpoints.clear();
  await Future<void>.delayed(const Duration(seconds: 1));
  return FakeMatrixApi.calledEndpoints.keys.any((e) => e.contains('/sync'));
}

/// The call events this client has sent to the server, as `type call_id`.
List<String> sentCallEvents() => [
  for (final MapEntry(:key, :value) in FakeMatrixApi.calledEndpoints.entries)
    if (key.contains('/send/m.call.'))
      for (final content in value)
        [
          key.split('/send/').last.split('/').first,
          (content is String ? jsonDecode(content) : content)['call_id'],
        ].join(' '),
];

/// Stands in for the native side of callkit, including the quirk that ending
/// an unanswered call is reported as declined.
class FakeCallkit {
  FakeCallkit() {
    _messenger
      ..setMockMethodCallHandler(_methods, _onCall)
      ..setMockMethodCallHandler(_events, (_) async => null);
  }

  static const _methods = MethodChannel('flutter_callkit_incoming');
  static const _events = MethodChannel('flutter_callkit_incoming_events');
  static TestDefaultBinaryMessenger get _messenger =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  /// The calls callkit knows, which outlive our process.
  final active = <String, Map<Object?, Object?>>{};

  /// Every method called, as `name call_id`.
  final log = <String>[];

  /// The parameters of the last call or missed-call notification.
  Map<Object?, Object?>? shown;

  List<String> get ringing => [
    for (final call in active.values)
      if (call['isAccepted'] != true) call['id'] as String,
  ];

  int count(String method, String callId) =>
      log.where((entry) => entry == '$method $callId').length;

  Future<void> accept(String callId) {
    active[callId]!['isAccepted'] = true;
    return _emit(fci.Event.actionCallAccept, active[callId]!);
  }

  Future<void> decline(String callId) =>
      _emit(fci.Event.actionCallDecline, active.remove(callId)!);

  Future<void> hangUp(String callId) =>
      _emit(fci.Event.actionCallEnded, active.remove(callId)!);

  Future<void> timeOut(String callId) =>
      _emit(fci.Event.actionCallTimeout, active.remove(callId)!);

  Future<Object?> _onCall(MethodCall call) async {
    final arguments = call.arguments;
    if (arguments is Map) log.add('${call.method} ${arguments['id']}');
    switch (call.method) {
      case 'showCallkitIncoming':
        shown = arguments as Map;
        active[arguments['id'] as String] = Map.of(arguments);
      case 'showMissCallNotification':
        shown = arguments as Map;
      case 'endCall':
        final ended = active.remove((arguments as Map)['id']);
        if (ended != null) {
          await _emit(
            ended['isAccepted'] == true
                ? fci.Event.actionCallEnded
                : fci.Event.actionCallDecline,
            ended,
          );
        }
      case 'activeCalls':
        return active.values.toList();
    }
    return null;
  }

  Future<void> _emit(fci.Event event, Map<Object?, Object?> body) async {
    await _messenger.handlePlatformMessage(
      _events.name,
      const StandardMethodCodec().encodeSuccessEnvelope({
        'event': event.name,
        'body': body,
      }),
      (_) {},
    );
  }
}
