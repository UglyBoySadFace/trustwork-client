// ignore_for_file: implementation_imports
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';
import 'package:matrix/src/voip/models/voip_id.dart';

import 'package:fluffychat/utils/call_to_connect.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'fake_call_to_connect_voip.dart';
import 'test_client.dart';
import 'trustwork_test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const peer = '@u420776836170:server';

  late Client client;
  late FakeVoip voip;
  late TestMatrixState matrix;
  late Map<String, Object?> response;
  late List<Map<String, dynamic>> requests;
  var n = 0;

  setUpAll(() async {
    client = await prepareTestClient(loggedIn: true);
    for (var i = 0; i < 200 && client.prevBatch == null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    client.backgroundSync = false;
    await client.abortSync();
  });

  setUp(() {
    mockSecureStorage();
    voip = FakeVoip(client);
    matrix = TestMatrixState(client: client)
      ..voipPlugin = FakeVoipPlugin(voip);
    requests = [];
    response = {
      'id': 7,
      'status': 'pending',
      'target_matrix_id': peer,
      'created_at': '2026-12-17T10:00:00Z',
      'matrix_room_id': '!delivery${n++}:server',
    };
    TrustworkApiService.instance.dio.httpClientAdapter = MockAdapter((
      options,
    ) async {
      requests.add(decodeRequestBody(options.data));
      return jsonBody(201, response);
    });
    FakeMatrixApi.calledEndpoints.clear();
  });

  String deliveryRoomId() => response['matrix_room_id']! as String;

  Future<void> syncRoom({
    Map<String, JoinedRoomUpdate>? join,
    Map<String, InvitedRoomUpdate>? invite,
  }) => client.handleSync(
    SyncUpdate(
      nextBatch: 'batch${n++}',
      rooms: RoomsUpdate(join: join, invite: invite),
    ),
  );

  Iterable<String> roomRequests() => FakeMatrixApi.calledEndpoints.keys.where(
    (e) => e.contains('/createRoom') || e.contains('/send/'),
  );

  test('calls in the room the request was delivered to', () async {
    await syncRoom(join: {deliveryRoomId(): JoinedRoomUpdate()});

    final outcome = await startCallToConnect(
      matrix: matrix,
      mxid: peer,
      extraId: 7,
    );

    expect((outcome as CallToConnectStarted).roomId, deliveryRoomId());
    expect(requests.single['target_matrix_id'], peer);
    expect(requests.single['extra_id'], 7);
    expect(voip.invites, [
      (roomId: deliveryRoomId(), type: CallType.kVoice, userId: peer),
    ]);
    // Neither a second room nor a second request card.
    expect(roomRequests(), isEmpty);
  });

  test('waits until the delivery room is joined, not just known', () async {
    final pending = startCallToConnect(matrix: matrix, mxid: peer);
    await syncRoom(invite: {deliveryRoomId(): InvitedRoomUpdate()});
    await pumpEventQueue();
    expect(client.getRoomById(deliveryRoomId()), isNotNull);
    expect(voip.invites, isEmpty);

    await syncRoom(join: {deliveryRoomId(): JoinedRoomUpdate()});

    expect(await pending, isA<CallToConnectStarted>());
    expect(voip.invites.single.roomId, deliveryRoomId());
  });

  test('gives up when the delivery room never syncs', () async {
    final outcome = await startCallToConnect(
      matrix: matrix,
      mxid: peer,
      roomSyncTimeout: const Duration(milliseconds: 20),
    );

    expect(outcome, isA<CallToConnectRoomUnavailable>());
    expect(voip.invites, isEmpty);
    expect(roomRequests(), isEmpty);
  });

  test('a pending request without a room is unavailable', () async {
    response['matrix_room_id'] = null;

    final outcome = await startCallToConnect(matrix: matrix, mxid: peer);

    expect(outcome, isA<CallToConnectRoomUnavailable>());
    expect(voip.invites, isEmpty);
    expect(roomRequests(), isEmpty);
  });

  test('a contact without a room is called in their direct chat', () async {
    response
      ..['matrix_room_id'] = null
      ..['status'] = 'accepted';
    const direct = '!direct:server';
    await client.handleSync(
      SyncUpdate(
        nextBatch: 'batch${n++}',
        rooms: RoomsUpdate(
          join: {
            direct: JoinedRoomUpdate(
              state: [
                MatrixEvent(
                  type: EventTypes.RoomMember,
                  content: {'membership': 'join'},
                  senderId: peer,
                  stateKey: peer,
                  eventId: '\$member',
                  originServerTs: DateTime(2026),
                ),
              ],
            ),
          },
        ),
        accountData: [
          BasicEvent(
            type: 'm.direct',
            content: {
              peer: [direct],
            },
          ),
        ],
      ),
    );

    final outcome = await startCallToConnect(matrix: matrix, mxid: peer);

    expect((outcome as CallToConnectStarted).roomId, direct);
    expect(voip.invites.single, (
      roomId: direct,
      type: CallType.kVoice,
      userId: peer,
    ));
  });

  test('a call that came in meanwhile is not stacked on', () async {
    final pending = startCallToConnect(matrix: matrix, mxid: peer);
    final other = VoipId(roomId: '!other:server', callId: 'other');
    voip.currentCID = other;
    await syncRoom(join: {deliveryRoomId(): JoinedRoomUpdate()});

    expect(await pending, isA<CallToConnectBusy>());
    expect(voip.invites, isEmpty);
    expect(voip.currentCID, other);
  });

  test('a failed call leaves no stuck call behind', () async {
    await syncRoom(join: {deliveryRoomId(): JoinedRoomUpdate()});
    voip.failure = StateError('no microphone');

    await expectLater(
      startCallToConnect(matrix: matrix, mxid: peer),
      throwsStateError,
    );

    expect(voip.invites, hasLength(1));
    expect(voip.calls, isEmpty);
    expect(voip.currentCID, isNull);
  });

  test('API errors reach the caller', () async {
    TrustworkApiService.instance.dio.httpClientAdapter = MockAdapter(
      (_) async => jsonBody(409, {'detail': 'accept it instead'}),
    );
    await expectLater(
      startCallToConnect(matrix: matrix, mxid: peer),
      throwsA(
        isA<DioException>().having((e) => e.response?.statusCode, 'status', 409),
      ),
    );
    expect(voip.currentCID, isNull);
  });
}
