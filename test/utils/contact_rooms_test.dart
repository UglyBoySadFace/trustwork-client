import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/utils/accept_contact_request.dart';
import 'package:fluffychat/utils/call_to_connect.dart';
import 'package:fluffychat/utils/contact_request_room_title.dart';
import 'package:fluffychat/utils/contact_rooms.dart';
import 'package:fluffychat/utils/contacts/contacts_cache.dart';
import 'package:fluffychat/utils/matrix_profile_privacy.dart';
import 'package:fluffychat/utils/push_helper.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/utils/trustwork_push_rules.dart';
import 'test_client.dart';
import 'trustwork_test_helpers.dart';

const bob = '@42055566677:example.invalid';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Client client;
  late TestMatrixState matrix;
  final requests = <String>[];
  var counter = 0;

  setUp(() async {
    mockSecureStorage();
    SharedPreferences.setMockInitialValues({});
    ContactRequestEventIndex.reset();
    requests.clear();
    client = await prepareTestClient(loggedIn: true);
    client.rooms.clear();
    client.accountData.remove('m.direct');
    matrix = TestMatrixState(
      client: client,
      store: await SharedPreferences.getInstance(),
    );
  });

  Room addRoom({Membership membership = Membership.join}) {
    final room = Room(
      id: '!pair${counter++}:example.invalid',
      client: client,
      membership: membership,
    );
    client.rooms.add(room);
    return room;
  }

  Event card(Room room, {required String from, required String to}) => Event(
    content: {
      'request_id': 7,
      'requester_matrix_id': from,
      'target_matrix_id': to,
    },
    type: contactRequestEventType,
    eventId: '\$card${counter++}',
    senderId: from,
    originServerTs: DateTime(2026, 12, 17),
    room: room,
  );

  Map<String, Object?> contactRequest(
    String status, {
    String? roomId,
    int id = 7,
  }) => {
    'id': id,
    'requester_id': 1,
    'target_matrix_id': bob,
    'status': status,
    'initial_message': null,
    'matrix_room_id': roomId,
    'created_at': '2026-12-17T10:00:00Z',
    'responded_at': null,
    'target': null,
  };

  void api(Future<ResponseBody> Function(RequestOptions options) handler) {
    TrustworkApiService.instance.dio.httpClientAdapter = MockAdapter((options) {
      requests.add('${options.method} ${options.path}');
      return handler(options);
    });
  }

  group('roomPartner', () {
    test('knows both sides of a pending request before m.direct does', () {
      final sent = addRoom();
      sent.lastEvent = card(sent, from: client.userID!, to: bob);
      final received = addRoom();
      received.lastEvent = card(received, from: bob, to: client.userID!);
      expect(roomPartner(sent), bob);
      expect(roomPartner(received), bob);
      expect(findContactRoom(client, bob), sent);
    });

    test('is nobody in a room with more people', () {
      final room = addRoom();
      for (final id in [client.userID!, bob, '@carol:example.invalid']) {
        room.setState(User(id, room: room, membership: 'join'));
      }
      expect(roomPartner(room), isNull);
      expect(findContactRoom(client, bob), isNull);
    });
  });

  group('contactRoomForCall', () {
    test('calls in the room of the text request sent before', () async {
      final room = addRoom();
      room.lastEvent = card(room, from: client.userID!, to: bob);
      api(
        (_) async => jsonBody(200, contactRequest('pending', roomId: room.id)),
      );

      expect(await contactRoomForCall(matrix, bob), room);
      expect(client.rooms, hasLength(1));
      expect(
        FakeMatrixApi.calledEndpoints.keys.where(
          (k) => k.contains('createRoom'),
        ),
        isEmpty,
      );
    });

    test('accepts the request they sent me and calls in its room', () async {
      final room = addRoom();
      room.lastEvent = card(room, from: bob, to: client.userID!);
      api((options) async {
        if (options.method == 'POST' && options.path.endsWith('/accept')) {
          return jsonBody(200, {'matrix_user_id': bob, 'display_name': 'Bob'});
        }
        if (options.method == 'POST') return jsonBody(409, {'detail': 'x'});
        if (options.path.contains('requests')) {
          return jsonBody(200, [
            {
              'id': 9,
              'requester': {'matrix_user_id': bob, 'display_name': 'Bob'},
              'status': 'pending',
              'initial_message': null,
              'created_at': '2026-12-17T10:00:00Z',
            },
          ]);
        }
        return jsonBody(200, []);
      });

      expect(await contactRoomForCall(matrix, bob), room);
      expect(requests.where((r) => r.contains('/9/accept')), hasLength(1));
      // The requester is told in the background.
      bool told() => FakeMatrixApi.calledEndpoints.keys.any(
        (k) => k.contains(contactAcceptedEventType),
      );
      for (var i = 0; i < 100 && !told(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(told(), isTrue);
    });

    test('a refusal that is not their request stays an error', () async {
      api(
        (options) async => options.method == 'POST'
            ? jsonBody(409, {'detail': 'x'})
            : jsonBody(200, []),
      );
      await expectLater(
        contactRoomForCall(matrix, bob),
        throwsA(isA<DioException>()),
      );
    });
  });

  group('incomingCallerName', () {
    test('falls back from the contact to the request to the number', () async {
      expect(
        await incomingCallerName(
          bob,
          room: null,
          contactsCache: ContactsCache(),
          loadRequests: () async => [],
        ),
        isNot(contains('@')),
      );
      final room = addRoom();
      room.lastEvent = card(room, from: bob, to: client.userID!)
        ..content['requester_display_name'] = 'Bob Novak';
      expect(
        await incomingCallerName(
          bob,
          room: room,
          contactsCache: ContactsCache(),
        ),
        'Bob Novak',
      );
    });

    test('does not hold the ringing up for a slow server', () async {
      final name = await incomingCallerName(
        bob,
        room: null,
        contactsCache: ContactsCache(),
        loadRequests: () => Future.delayed(const Duration(days: 1), () => []),
        timeout: const Duration(milliseconds: 10),
      );
      expect(name, isNot(contains('@')));
    });
  });

  test('push rules: notify about accepts, mute automatic invites', () async {
    client.accountData['m.push_rules'] = BasicEvent(
      type: 'm.push_rules',
      content: {
        'global': {
          'override': [
            for (final id in ['com.trustwork.contact_request'])
              {
                'rule_id': id,
                'default': false,
                'enabled': true,
                'actions': ['notify'],
              },
          ],
        },
      },
    );
    FakeMatrixApi.calledEndpoints.clear();
    final put = <String>[];
    final api = FakeMatrixApi.currentApi!;
    for (final type in [autoInvitePushRuleId, contactAcceptedEventType]) {
      api.api['PUT']!['/client/v3/pushrules/global/override/$type'] = (req) {
        put.add('$type $req');
        return {};
      };
    }
    await ensureTrustworkPushRules(client);
    expect(put.first, contains('"actions":[]'));
    expect(put.first, contains('content.reason'));
    expect(put.last, startsWith(contactAcceptedEventType));
    expect(
      FakeMatrixApi.calledEndpoints.keys.where(
        (k) => k.endsWith('/com.trustwork.contact_request'),
      ),
      isEmpty,
      reason: 'a rule that exists (maybe switched off) is left alone',
    );
  });

  test('my real name is taken out of the public Matrix profile', () async {
    final api = FakeMatrixApi.currentApi!;
    final path =
        '/client/v3/profile/${Uri.encodeComponent(client.userID!)}/displayname';
    final written = <Object?>[];
    var name = 'Alice Real';
    api.api['GET']![path] = (_) => {'displayname': name};
    api.api['PUT']![path] = (req) {
      written.add(req);
      name = '';
      return {};
    };
    await clearMatrixDisplayName(client);
    expect(written.single.toString(), contains('"displayname":""'));
    await clearMatrixDisplayName(client);
    expect(written, hasLength(1), reason: 'nothing left to clear');
  });
}
