import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/utils/call_history/call_history_service.dart';
import 'package:fluffychat/utils/contact_request_room_title.dart';
import '../test_client.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Client client;
  late String me;
  const peer = '@bob:server';
  var counter = 0;

  setUpAll(() async {
    client = await prepareTestClient(loggedIn: true);
    me = client.userID!;
  });

  Room newRoom() => Room(id: '!calls${counter++}:server', client: client);

  final t0 = DateTime(2026, 8, 20, 14);

  Event call(
    Room room,
    String type,
    String callId, {
    required String sender,
    int atSeconds = 0,
    String? reason,
    String? eventId,
  }) => Event(
    content: <String, dynamic>{
      'call_id': callId,
      'version': '1',
      'reason': ?reason,
    },
    type: type,
    eventId: eventId ?? '\$e${counter++}',
    senderId: sender,
    originServerTs: t0.add(Duration(seconds: atSeconds)),
    room: room,
  );

  group('deriveEntries', () {
    test('answered outgoing call has a duration', () {
      final room = newRoom();
      final entries = CallHistoryService.deriveEntries(room, [
        call(room, EventTypes.CallInvite, 'c1', sender: me),
        call(room, EventTypes.CallAnswer, 'c1', sender: peer, atSeconds: 5),
        call(room, EventTypes.CallHangup, 'c1', sender: me, atSeconds: 65),
      ]);
      expect(entries, hasLength(1));
      final e = entries.single;
      expect(e.direction, CallHistoryDirection.outgoing);
      expect(e.outcome, CallOutcome.answered);
      expect(e.duration, const Duration(minutes: 1));
      expect(e.peerMxid, peer);
      expect(e.startedAt, t0);
    });

    test('incoming hung up by the caller is missed', () {
      final room = newRoom();
      final e = CallHistoryService.deriveEntries(room, [
        call(room, EventTypes.CallInvite, 'c2', sender: peer),
        call(room, EventTypes.CallHangup, 'c2', sender: peer, atSeconds: 20),
      ]).single;
      expect(e.direction, CallHistoryDirection.incoming);
      expect(e.outcome, CallOutcome.missed);
      expect(e.duration, isNull);
    });

    test('incoming with no end event, or timed out, is missed', () {
      final room = newRoom();
      final entries = CallHistoryService.deriveEntries(room, [
        call(room, EventTypes.CallInvite, 'ring', sender: peer),
        call(room, EventTypes.CallInvite, 'timeout', sender: peer),
        call(
          room,
          EventTypes.CallHangup,
          'timeout',
          sender: me,
          atSeconds: 60,
          reason: 'invite_timeout',
        ),
      ]);
      expect(entries.map((e) => e.outcome), everyElement(CallOutcome.missed));
      expect(entries, hasLength(2));
    });

    test('incoming rejected by me is declined', () {
      final room = newRoom();
      final e = CallHistoryService.deriveEntries(room, [
        call(room, EventTypes.CallInvite, 'c3', sender: peer),
        call(room, EventTypes.CallReject, 'c3', sender: me, atSeconds: 3),
      ]).single;
      expect(e.outcome, CallOutcome.declined);
    });

    CallOutcome incomingEndedByMe(
      String type, {
      required int atSeconds,
      String? reason,
    }) {
      final room = newRoom();
      return CallHistoryService.deriveEntries(room, [
        call(room, EventTypes.CallInvite, 'in', sender: peer),
        call(
          room,
          type,
          'in',
          sender: me,
          atSeconds: atSeconds,
          reason: reason,
        ),
      ]).single.outcome;
    }

    test('incoming that rang out on my side is missed', () {
      // The SDK sends this reason whatever ended the call.
      expect(
        incomingEndedByMe(
          EventTypes.CallHangup,
          atSeconds: 60,
          reason: 'userHangup',
        ),
        CallOutcome.missed,
      );
    });

    test('a late decline and an early hang-up of mine stay declined', () {
      expect(
        incomingEndedByMe(EventTypes.CallReject, atSeconds: 58),
        CallOutcome.declined,
      );
      expect(
        incomingEndedByMe(
          EventTypes.CallHangup,
          atSeconds: 5,
          reason: 'userHangup',
        ),
        CallOutcome.declined,
      );
    });

    test('incoming while I was in another call is missed', () {
      expect(
        incomingEndedByMe(
          EventTypes.CallReject,
          atSeconds: 1,
          reason: 'user_busy',
        ),
        CallOutcome.missed,
      );
    });

    test('incoming without a microphone to answer with is missed', () {
      expect(
        incomingEndedByMe(
          EventTypes.CallReject,
          atSeconds: 1,
          reason: 'user_media_failed',
        ),
        CallOutcome.missed,
      );
    });

    test('outgoing to a busy callee is cancelled', () {
      final room = newRoom();
      final e = CallHistoryService.deriveEntries(room, [
        call(room, EventTypes.CallInvite, 'busy', sender: me),
        call(
          room,
          EventTypes.CallReject,
          'busy',
          sender: peer,
          atSeconds: 1,
          reason: 'user_busy',
        ),
      ]).single;
      expect(e.outcome, CallOutcome.cancelled);
    });

    test('unanswered call to a stranger knows who it was for', () {
      final room = newRoom();
      final invite = call(room, EventTypes.CallInvite, 'out', sender: me);
      invite.content['invitee'] = peer;
      expect(
        CallHistoryService.deriveEntries(room, [invite]).single.peerMxid,
        peer,
      );
    });

    test('unanswered outgoing is cancelled', () {
      final room = newRoom();
      final e = CallHistoryService.deriveEntries(room, [
        call(room, EventTypes.CallInvite, 'c4', sender: me),
        call(room, EventTypes.CallReject, 'c4', sender: peer, atSeconds: 4),
      ]).single;
      expect(e.direction, CallHistoryDirection.outgoing);
      expect(e.outcome, CallOutcome.cancelled);
    });

    test('glare loser is dropped and duplicate call ids collapse', () {
      final room = newRoom();
      final entries = CallHistoryService.deriveEntries(room, [
        // Both sides invite at once; mine is replaced by the peer's call.
        call(room, EventTypes.CallInvite, 'mine', sender: me),
        call(
          room,
          EventTypes.CallHangup,
          'mine',
          sender: me,
          atSeconds: 1,
          reason: 'replaced',
        ),
        call(room, EventTypes.CallInvite, 'theirs', sender: peer),
        // Same invite delivered twice (other device / resend).
        call(room, EventTypes.CallInvite, 'theirs', sender: peer, atSeconds: 1),
        call(room, EventTypes.CallAnswer, 'theirs', sender: me, atSeconds: 2),
      ]);
      expect(entries, hasLength(1));
      expect(entries.single.callId, 'theirs');
      expect(entries.single.outcome, CallOutcome.answered);
      expect(entries.single.direction, CallHistoryDirection.incoming);
    });

    test('calls without an invite are skipped; newest first', () {
      final room = newRoom();
      final entries = CallHistoryService.deriveEntries(room, [
        call(room, EventTypes.CallHangup, 'orphan', sender: peer),
        call(room, EventTypes.CallInvite, 'old', sender: peer),
        call(room, EventTypes.CallInvite, 'new', sender: me, atSeconds: 100),
      ]);
      expect(entries.map((e) => e.callId), ['new', 'old']);
    });
  });

  group('service', () {
    test('forRoom, entries and missedSince respect lastSeen', () async {
      final service = CallHistoryService(client);
      final a = newRoom();
      final b = newRoom();
      service.debugSeed(a, [
        call(a, EventTypes.CallInvite, 'a1', sender: peer),
        call(a, EventTypes.CallInvite, 'a2', sender: peer, atSeconds: 600),
        call(a, EventTypes.CallInvite, 'a3', sender: me, atSeconds: 700),
      ]);
      service.debugSeed(b, [
        call(b, EventTypes.CallInvite, 'b1', sender: peer, atSeconds: 300),
      ]);

      expect(service.loaded, isTrue);
      expect(service.forRoom(a.id).map((e) => e.callId), ['a3', 'a2', 'a1']);
      expect(service.entries.map((e) => e.callId), ['a3', 'a2', 'b1', 'a1']);
      expect(service.missedSince(a.id, null), 2);
      expect(service.missedSince(a.id, t0.add(const Duration(seconds: 1))), 1);
      expect(service.missedSince(a.id, t0.add(const Duration(hours: 1))), 0);
      expect(service.missedSince('!none:server', null), 0);
      await service.dispose();
    });

    test('watch emits current entries then updates', () async {
      final service = CallHistoryService(client);
      final room = newRoom();
      final emissions = <int>[];
      final sub = service.watch().listen((e) => emissions.add(e.length));
      await pumpEventQueue();
      service.debugSeed(room, [
        call(room, EventTypes.CallInvite, 'w1', sender: peer),
      ]);
      await pumpEventQueue();
      expect(emissions, [0, 1]);
      await sub.cancel();
      await service.dispose();
    });

    Future<void> sync(
      String roomId,
      List<MatrixEvent> events, {
      List<MatrixEvent> state = const [],
    }) => client.handleSync(
      SyncUpdate(
        nextBatch: 'calls${counter++}',
        rooms: RoomsUpdate(
          join: {
            roomId: JoinedRoomUpdate(
              state: state,
              timeline: TimelineUpdate(events: events),
            ),
          },
        ),
      ),
    );

    MatrixEvent stored(
      String type,
      Map<String, Object?> content, {
      String sender = peer,
      String? stateKey,
      int atSeconds = 0,
    }) => MatrixEvent(
      type: type,
      content: content,
      senderId: sender,
      stateKey: stateKey,
      eventId: '\$e${counter++}',
      originServerTs: t0.add(Duration(seconds: atSeconds)),
    );

    test("calls in a contact request's room are history before it's accepted, "
        'calls in a group are not', () async {
      ContactRequestEventIndex.reset();
      const request = '!calls-request:server';
      const group = '!calls-group:server';
      final invite = {'call_id': 'before', 'version': '1'};
      await sync(request, [
        stored(contactRequestEventType, {
          'request_id': 1,
          'requester_matrix_id': peer,
          'target_matrix_id': me,
        }),
        stored(EventTypes.CallInvite, invite, atSeconds: 1),
        // A call leaves many of these; the request must be found behind them.
        for (var i = 0; i < 40; i++)
          stored(EventTypes.CallCandidates, {'call_id': 'before'}),
        stored(EventTypes.CallHangup, invite, atSeconds: 9),
      ]);
      await sync(
        group,
        [stored(EventTypes.CallInvite, invite)],
        state: [
          stored(EventTypes.RoomName, {'name': 'Group'}, stateKey: ''),
        ],
      );
      final room = client.getRoomById(request)!;
      expect(room.isDirectChat, isFalse);

      final service = CallHistoryService(client);
      addTearDown(service.dispose);
      await service.start();

      expect(service.forRoom(request).single.outcome, CallOutcome.missed);
      expect(service.forRoom(request).single.peerMxid, peer);
      expect(service.forRoom(group), isEmpty);
      expect(latestContactRequestEvent(room)?.senderId, peer);

      // And live.
      await sync(request, [
        stored(EventTypes.CallInvite, {
          'call_id': 'live',
          'version': '1',
        }, atSeconds: 60),
      ]);
      await pumpEventQueue();
      expect(service.forRoom(request).map((e) => e.callId), ['live', 'before']);
    });
  });
}
