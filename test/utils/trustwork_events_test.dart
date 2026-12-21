import 'dart:convert';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/accept_contact_request.dart';
import 'package:fluffychat/utils/contact_request_room_title.dart';
import 'package:fluffychat/utils/contacts/contacts_cache.dart';
import 'package:fluffychat/utils/trustwork_events.dart';
import 'test_client.dart';

const roomId = '!1234:fakeServer.notExisting';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Client client;
  late Room room;

  setUpAll(() async {
    client = await prepareTestClient(loggedIn: true);
    room = Room(id: roomId, client: client);
  });

  Event buildGroupInviteEvent({String? inviteeMatrixId = '@bob:server'}) =>
      Event(
        content: <String, dynamic>{
          'group_id': 5,
          'group_name': 'Hikers',
          'admin_matrix_id': '@admin:server',
          'admin_display_name': 'Admin',
          'invitee_matrix_id': ?inviteeMatrixId,
          'status': 'invited',
        },
        type: 'com.trustwork.group_invite',
        eventId: '\$invite5',
        senderId: '@trustwork-bot:server',
        originServerTs: DateTime.now(),
        room: room,
      );

  group('isSilentEvent', () {
    test('suppresses the notification for the inviting admin', () {
      final event = buildGroupInviteEvent(inviteeMatrixId: '@bob:server');
      expect(
        isSilentEvent(event, client.userID),
        isTrue,
        reason:
            'client.userID (${client.userID}) is not the invitee, so the '
            'admin should not be notified about their own invite.',
      );
    });

    test('does not suppress the notification for the actual invitee', () {
      final event = buildGroupInviteEvent(inviteeMatrixId: client.userID);
      expect(isSilentEvent(event, client.userID), isFalse);
    });

    test('fails open when invitee_matrix_id is missing', () {
      final event = buildGroupInviteEvent(inviteeMatrixId: null);
      expect(isSilentEvent(event, client.userID), isFalse);
    });

    test('ignores events of a different type', () {
      final event = Event(
        content: const <String, dynamic>{'body': 'hi'},
        type: 'm.room.message',
        eventId: '\$msg1',
        senderId: '@admin:server',
        originServerTs: DateTime.now(),
        room: room,
      );
      expect(isSilentEvent(event, client.userID), isFalse);
    });
  });

  Event event(
    String type,
    Map<String, dynamic> content, {
    String sender = '@42012345678:server',
    String? stateKey,
  }) => Event(
    content: content,
    type: type,
    eventId: '\$e',
    senderId: sender,
    stateKey: stateKey,
    originServerTs: DateTime(2026, 12, 17),
    room: room,
  );

  Future<ContactsCache> cacheWith(Map<String, String> contacts) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      ContactsCache.storageKey: jsonEncode(contacts),
    });
    return ContactsCache()
      ..loadFromStore(await SharedPreferences.getInstance());
  }

  group('isSilentEvent: invites and accepts', () {
    Event invite(String? userId, String? reason) => event(
      EventTypes.RoomMember,
      {'membership': 'invite', 'reason': ?reason},
      stateKey: userId,
    );

    test('my own request pulling me into its room is silent', () {
      expect(
        isSilentEvent(invite(client.userID, autoInviteReason), client.userID),
        isTrue,
      );
    });

    test('an invite from a person still notifies', () {
      expect(
        isSilentEvent(invite(client.userID, null), client.userID),
        isFalse,
      );
    });

    test('an accept notifies unless it happened in a call', () {
      expect(
        isSilentEvent(
          event(contactAcceptedEventType, {'request_id': 1}),
          client.userID,
        ),
        isFalse,
      );
      expect(
        isSilentEvent(
          event(contactAcceptedEventType, {
            'request_id': 1,
            contactAcceptedInCallKey: true,
          }),
          client.userID,
        ),
        isTrue,
      );
    });
  });

  group('trustworkNotification', () {
    late L10n l10n;
    setUp(() async => l10n = await lookupL10n(const Locale('en')));

    test('a request names the requester and quotes their message', () async {
      final cache = await cacheWith({});
      final content = {'request_id': 1, 'requester_display_name': 'Ada'};
      final plain = trustworkNotification(
        event(contactRequestEventType, content),
        cache,
        l10n,
      );
      expect(plain?.title, 'Ada');
      expect(plain?.body, 'wants to connect with you');
      final withMessage = trustworkNotification(
        event(contactRequestEventType, {
          ...content,
          'initial_message': 'Hi from the fair',
        }),
        cache,
        l10n,
      );
      expect(withMessage?.body, 'Contact request: Hi from the fair');
    });

    test('a request for a company names the company', () async {
      final notification = trustworkNotification(
        event(contactRequestEventType, {
          'request_id': 1,
          'requester_display_name': 'Ada',
          'business': {'id': 3, 'name': 'Acme'},
        }),
        await cacheWith({}),
        l10n,
      );
      expect(notification?.title, 'Ada (Acme)');
    });

    test('an accept shows the new contact by name', () async {
      final notification = trustworkNotification(
        event(contactAcceptedEventType, {'request_id': 1}),
        await cacheWith({'@42012345678:server': 'Bob Novak'}),
        l10n,
      );
      expect(notification?.title, 'Bob Novak');
      expect(notification?.body, 'accepted your contact request');
    });

    test('nobody is shown as a raw Matrix ID or an unknown event', () async {
      final cache = await cacheWith({});
      for (final type in trustworkCardEventTypes) {
        final notification = trustworkNotification(
          event(type, const {}),
          cache,
          l10n,
        );
        expect(notification, isNotNull, reason: type);
        for (final text in [notification!.title, notification.body]) {
          expect(text, isNot(contains('@')), reason: type);
          expect(text, isNot(contains('com.trustwork')), reason: type);
        }
        expect(
          trustworkEventPreview(event(type, const {}), l10n),
          isNotNull,
          reason: type,
        );
      }
    });

    test('ordinary messages keep their own text', () async {
      final message = event(EventTypes.Message, {
        'msgtype': 'm.text',
        'body': 'hi',
      });
      expect(trustworkNotification(message, await cacheWith({}), l10n), isNull);
      expect(trustworkEventPreview(message, l10n), isNull);
    });
  });
}
