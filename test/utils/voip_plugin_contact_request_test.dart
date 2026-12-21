import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';
// ignore: implementation_imports
import 'package:matrix/src/voip/models/call_options.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/utils/voip_plugin.dart';
import 'fake_call_to_connect_voip.dart';
import 'test_client.dart';
import 'trustwork_test_helpers.dart';

/// Answering a call in a contact-request delivery room accepts the request,
/// but only when it was theirs.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const peer = '@u420776836170:server';

  late Client client;
  late VoipPlugin plugin;
  late List<String> requests;
  var n = 0;

  setUpAll(() async {
    client = await prepareTestClient(loggedIn: true);
    for (var i = 0; i < 200 && client.prevBatch == null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    client.backgroundSync = false;
    await client.abortSync();
    final me = Uri.encodeComponent(client.userID!);
    FakeMatrixApi
        .currentApi!
        .api['PUT']!['/client/v3/user/$me/account_data/m.direct'] = (_) =>
        <String, Object?>{};
  });

  /// The requests that accept something; looking one up is fine.
  Iterable<String> accepts() => requests.where((r) => r.endsWith('/accept'));

  setUp(() async {
    mockSecureStorage();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    requests = [];
    TrustworkApiService.instance.dio.httpClientAdapter = MockAdapter((
      options,
    ) async {
      requests.add('${options.method} ${options.path}');
      return options.path.endsWith('/accept')
          ? jsonBody(200, {'matrix_user_id': peer, 'display_name': 'Bob'})
          : jsonBody(200, const []);
    });
    plugin = VoipPlugin(
      TestMatrixState(
        client: client,
        store: await SharedPreferences.getInstance(),
      ),
    );
    addTearDown(plugin.dispose);
    FakeMatrixApi.calledEndpoints.clear();
  });

  /// An incoming call from [peer] in a room holding [requester]'s card and
  /// the traces of earlier calls.
  Future<CallSession> callIn({
    required String requester,
    int earlierCallEvents = 0,
    bool accepted = false,
  }) async {
    final roomId = '!delivery${n++}:server';
    await client.handleSync(
      SyncUpdate(
        nextBatch: 'batch${n++}',
        rooms: RoomsUpdate(
          join: {
            roomId: JoinedRoomUpdate(
              timeline: TimelineUpdate(
                events: [
                  MatrixEvent(
                    type: 'com.trustwork.contact_request',
                    content: {
                      'request_id': 7,
                      'requester_matrix_id': requester,
                    },
                    senderId: requester,
                    eventId: '\$card$n',
                    originServerTs: DateTime(2026, 12, 17),
                  ),
                  if (accepted)
                    MatrixEvent(
                      type: 'com.trustwork.contact_accepted',
                      content: const {},
                      senderId: client.userID!,
                      eventId: '\$accepted$n',
                      originServerTs: DateTime(2026, 12, 17),
                    ),
                  for (var i = 0; i < earlierCallEvents; i++)
                    MatrixEvent(
                      type: EventTypes.CallCandidates,
                      content: {'call_id': 'earlier$i'},
                      senderId: peer,
                      eventId: '\$earlier$n-$i',
                      originServerTs: DateTime(2026, 12, 17, 1),
                    ),
                ],
              ),
            ),
          },
        ),
      ),
    );
    return CallSession(
      CallOptions(
        callId: 'call$n',
        type: CallType.kVoice,
        dir: CallDirection.kIncoming,
        room: client.getRoomById(roomId)!,
        voip: FakeVoip(client),
        localPartyId: 'party',
        iceServers: const [],
      ),
    )..remoteUserId = peer;
  }

  test("accepts the caller's request and makes the room our chat", () async {
    final call = await callIn(requester: peer);
    expect(await plugin.contactRequestIdForCall(call), 7);

    await plugin.acceptContactRequestForCall(call);
    await pumpEventQueue();

    expect(requests, contains('POST /contacts/requests/7/accept'));
    // The room's members aren't in memory; the call says who it is.
    final direct = FakeMatrixApi.calledEndpoints.entries
        .where((e) => e.key.contains('/account_data/m.direct'))
        .expand((e) => e.value)
        .single
        .toString();
    expect(direct, contains(peer));
    expect(direct, contains(call.room.id));
  });

  test('finds the request behind several unanswered calls', () async {
    final call = await callIn(requester: peer, earlierCallEvents: 60);
    expect(await plugin.contactRequestIdForCall(call), 7);
  });

  test('does not accept a request again at the next call', () async {
    final call = await callIn(requester: peer, accepted: true);
    // The call screen still finds it.
    expect(await plugin.contactRequestIdForCall(call), 7);

    await plugin.acceptContactRequestForCall(call);
    await pumpEventQueue();

    expect(accepts(), isEmpty);
  });

  test('being called back does not accept my own request', () async {
    final call = await callIn(requester: client.userID!);
    expect(await plugin.contactRequestIdForCall(call), isNull);

    await plugin.acceptContactRequestForCall(call);

    expect(accepts(), isEmpty);
  });
}
