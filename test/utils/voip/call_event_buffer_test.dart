import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/utils/voip/call_event_buffer.dart';
import 'call_test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Client client;
  late Room room;
  late CallEventBuffer buffer;

  /// What a [VoIP] created after the buffer gets to see, per batch.
  late List<List<String>> seen;

  void listen() => client.onCallEvents.stream.listen(
    (batch) => seen.add([
      for (final event in batch) '${event.type} ${event.content['call_id']}',
    ]),
  );

  setUp(() async {
    (client, room) = await prepareCallClient();
    buffer = CallEventBuffer.of(client);
    seen = [];
  });

  tearDown(() => client.dispose());

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test('an expired invite does not take a fresh one with it', () async {
    listen();
    await receive(room, [
      callEvent(EventTypes.CallInvite, 'old', age: const Duration(minutes: 5)),
      callEvent(EventTypes.CallInvite, 'new'),
    ]);
    expect(seen, [
      ['m.call.invite new'],
    ]);
  });

  test('replays a call in one ordered batch, once', () async {
    await receive(room, [callEvent(EventTypes.CallInvite, 'call')]);
    await receive(room, [callEvent(EventTypes.CallCandidates, 'call')]);
    listen();
    buffer
      ..connect((_) => false)
      ..replay();
    await settle();
    const whole = ['m.call.invite call', 'm.call.candidates call'];
    expect(seen, [whole]);

    buffer.replay();
    await settle();
    expect(seen, [whole]);
  });

  for (final oneBatch in [true, false]) {
    test('does not replay a call that is over (one batch: $oneBatch)', () async {
      final events = [
        callEvent(EventTypes.CallInvite, 'call'),
        callEvent(EventTypes.CallHangup, 'call'),
      ];
      if (oneBatch) {
        await receive(room, events);
      } else {
        await receive(room, [events.first]);
        await receive(room, [events.last]);
      }
      listen();
      buffer
        ..connect((_) => false)
        ..replay();
      await settle();
      expect(seen, isEmpty);
      expect(buffer.isOver('call'), isTrue);
      expect(buffer.wasMissed('call'), isTrue);
    });
  }

  test('a call answered on another device was not missed', () async {
    await receive(room, [callEvent(EventTypes.CallInvite, 'call')]);
    await receive(room, [
      callEvent(EventTypes.CallAnswer, 'call', sender: client.userID!),
    ]);
    await receive(room, [callEvent(EventTypes.CallHangup, 'call')]);
    expect(buffer.isOver('call'), isTrue);
    expect(buffer.wasMissed('call'), isFalse);
  });

  test('drops a late invite of a call that is over', () async {
    buffer.markOver('call');
    listen();
    await receive(room, [callEvent(EventTypes.CallInvite, 'call')]);
    expect(seen.expand((batch) => batch), isEmpty);
  });

  test('does not replay our own outgoing call', () async {
    await receive(room, [
      callEvent(EventTypes.CallInvite, 'call', sender: client.userID!),
    ]);
    listen();
    buffer
      ..connect((_) => false)
      ..replay();
    await settle();
    expect(seen, isEmpty);
  });

  test('gives back what came in while the SDK created the call', () async {
    var created = false;
    buffer.connect((_) => created);
    await receive(room, [callEvent(EventTypes.CallInvite, 'call')]);
    await receive(room, [callEvent(EventTypes.CallCandidates, 'call')]);
    created = true;
    await receive(room, [callEvent(EventTypes.CallCandidates, 'call')]);
    listen();
    expect(buffer.redeliver('call'), isTrue);
    await settle();
    expect(seen, [
      ['m.call.candidates call'],
    ]);
    expect(buffer.redeliver('call'), isFalse);
  });

  test('keeps few calls, and none that expired', () async {
    for (var i = 0; i < 20; i++) {
      await receive(room, [callEvent(EventTypes.CallInvite, 'call$i')]);
    }
    expect(buffer.length, 5);

    await receive(room, [
      callEvent(
        EventTypes.CallInvite,
        'short',
        content: {'lifetime': 200},
      ),
    ]);
    expect(buffer.expiryOf('short'), isNotNull);
    await Future<void>.delayed(const Duration(milliseconds: 250));
    listen();
    buffer
      ..connect((_) => false)
      ..replay();
    await settle();
    expect(seen.expand((batch) => batch), isNot(contains('m.call.invite short')));
  });

  group('inviteTimeLeft', () {
    Event invite({required Duration age, required Duration clockAhead}) =>
        Event.fromMatrixEvent(
          callEvent(EventTypes.CallInvite, 'call', age: age),
          room,
        )..originServerTs = DateTime.now().subtract(age + clockAhead);

    test('trusts the server, not the clock of this phone', () {
      final left = inviteTimeLeft(
        invite(
          age: const Duration(seconds: 10),
          clockAhead: const Duration(hours: 1),
        ),
      );
      expect(left, const Duration(seconds: 50));
    });

    test('counts the time since an event was stored', () {
      final left = inviteTimeLeft(
        invite(
          age: const Duration(seconds: 10),
          clockAhead: const Duration(seconds: 30),
        ),
        receivedBefore: true,
      );
      expect(left.inSeconds, inInclusiveRange(19, 20));
    });
  });
}
