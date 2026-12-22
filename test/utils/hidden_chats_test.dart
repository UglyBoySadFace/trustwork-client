import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/l10n/l10n_en.dart';
import 'package:fluffychat/utils/contact_request_errors.dart';
import 'package:fluffychat/utils/contact_request_room_title.dart';
import 'package:fluffychat/utils/hidden_chats.dart';
import 'test_client.dart';

const bob = '@42055566677:example.invalid';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Client client;
  var counter = 0;

  setUp(() async {
    client = await prepareTestClient(loggedIn: true);
    client.accountData.remove(hiddenChatsAccountDataType);
    final api = FakeMatrixApi.currentApi!;
    api.api['PUT']!['/client/v3/user/${Uri.encodeComponent(client.userID!)}/account_data/$hiddenChatsAccountDataType'] =
        (_) => {};
  });

  Event message(Room room, int day) => Event(
    content: {'msgtype': 'm.text', 'body': 'hi'},
    type: EventTypes.Message,
    eventId: '\$m${counter++}',
    senderId: bob,
    originServerTs: DateTime(2026, 12, day),
    room: room,
  );

  Room pairRoom() {
    final room = Room(
      id: '!pair${counter++}:example.invalid',
      client: client,
      membership: Membership.join,
    );
    room.lastEvent = Event(
      content: {
        'request_id': 1,
        'requester_matrix_id': bob,
        'target_matrix_id': client.userID,
      },
      type: contactRequestEventType,
      eventId: '\$cr${counter++}',
      senderId: bob,
      originServerTs: DateTime(2026, 12, 1),
      room: room,
    );
    // The chat of an accepted contact: both of us are members.
    for (final id in [client.userID!, bob]) {
      room.setState(User(id, room: room, membership: 'join'));
    }
    client.rooms.add(room);
    return room;
  }

  test('a hidden 1:1 chat comes back with the next message', () async {
    final room = pairRoom();
    room.lastEvent = message(room, 10);
    expect(canHideChat(room), isTrue);

    await hideChat(room);
    expect(isChatHidden(room), isTrue);
    expect(room.membership, Membership.join, reason: 'hidden, not left');

    room.lastEvent = message(room, 11);
    expect(isChatHidden(room), isFalse);
  });

  test('rooms that are not a 1:1 with someone are left, not hidden', () {
    final alone = Room(
      id: '!alone:example.invalid',
      client: client,
      membership: Membership.join,
    );
    expect(canHideChat(alone), isFalse);
    final invite = pairRoom()..membership = Membership.invite;
    expect(canHideChat(invite), isFalse);
  });

  group('contactRequestErrorText', () {
    final l10n = L10nEn();
    DioException refusal(int status, String detail) => DioException(
      requestOptions: RequestOptions(path: '/contacts/requests'),
      response: Response(
        requestOptions: RequestOptions(path: '/contacts/requests'),
        statusCode: status,
        data: {'detail': detail},
      ),
    );

    test('never says that they blocked me', () {
      for (final detail in [
        'This user has blocked you',
        "The request couldn't be sent",
      ]) {
        final text = contactRequestErrorText(refusal(403, detail), l10n);
        expect(text, l10n.contactRequestNotSent);
        expect(text.toLowerCase(), isNot(contains('block')));
      }
    });

    test('my own block is explained', () {
      expect(
        contactRequestErrorText(refusal(403, youBlockedThemDetail), l10n),
        l10n.contactRequestYouBlockedThem,
      );
    });
  });
}
