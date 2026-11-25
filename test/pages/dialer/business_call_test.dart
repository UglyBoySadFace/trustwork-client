import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:api_client/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/pages/dialer/view_model/caller_identity_view_model.dart';
import 'package:fluffychat/pages/dialer/widgets/incoming_call_view.dart';
import 'package:fluffychat/utils/contacts/contacts_cache.dart';
import '../../design_goldens/golden_harness.dart';

const _peer = '@u420776836170:trustwork.onmatrix.chat';

const _acme = ContactBusiness(
  id: 7,
  name: 'Long Company Name',
  description: 'We fix bikes',
);

IncomingContactRequest _request({bool business = true}) =>
    IncomingContactRequest((b) {
      b
        ..id = 7
        ..status = 'pending'
        ..createdAt = DateTime.utc(2026, 11, 25)
        ..requester.matrixUserId = _peer
        ..requester.displayName = 'Name Surname'
        ..requesterSharingPreferences.replace(SharingPreferences());
      if (business) {
        b.business
          ..id = 7
          ..name = 'Long Company Name'
          ..description = 'We fix bikes';
      }
    });

Future<ContactsCache> _cache({
  Map<String, String> contacts = const {},
  Map<String, ContactBusiness> businesses = const {},
}) async {
  SharedPreferences.setMockInitialValues({
    ContactsCache.storageKey: jsonEncode(contacts),
    ContactsCache.businessStorageKey: jsonEncode(
      businesses.map((key, value) => MapEntry(key, value.toJson())),
    ),
  });
  return ContactsCache()..loadFromStore(await SharedPreferences.getInstance());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CallerIdentityViewModel', () {
    test('a stranger calling for a business carries the company', () async {
      final vm = CallerIdentityViewModel(
        peerMxid: _peer,
        isOutgoing: false,
        contactsCache: await _cache(),
        fallbackName: 'room',
        loadIncomingRequests: () async => [_request()],
      );
      addTearDown(vm.dispose);
      await pumpEventQueue();

      expect(vm.value.business, _acme);
      // The person is still named: they are the one "calling by".
      expect(vm.value.name, 'Name Surname');
      expect(vm.value.showNotContactBadge, isTrue);
    });

    test('a personal request carries no company', () async {
      final vm = CallerIdentityViewModel(
        peerMxid: _peer,
        isOutgoing: false,
        contactsCache: await _cache(),
        fallbackName: 'room',
        loadIncomingRequests: () async => [_request(business: false)],
      );
      addTearDown(vm.dispose);
      await pumpEventQueue();

      expect(vm.value.business, isNull);
      expect(vm.value.name, 'Name Surname');
    });

    test('a business contact calling again is still the company', () async {
      final vm = CallerIdentityViewModel(
        peerMxid: _peer,
        isOutgoing: false,
        contactsCache: await _cache(
          contacts: {_peer: 'Name Surname'},
          businesses: {_peer: _acme},
        ),
        fallbackName: 'room',
        loadIncomingRequests: () async => fail('contacts need no lookup'),
      );
      addTearDown(vm.dispose);

      expect(vm.value.business, _acme);
      expect(vm.value.isContact, isTrue);
    });

    test('calling a business contact myself shows the person', () async {
      final vm = CallerIdentityViewModel(
        peerMxid: _peer,
        isOutgoing: true,
        contactsCache: await _cache(
          contacts: {_peer: 'Name Surname'},
          businesses: {_peer: _acme},
        ),
        fallbackName: 'room',
      );
      addTearDown(vm.dispose);

      expect(vm.value.business, isNull);
    });
  });

  testWidgets('incoming business call leads with the company', (tester) async {
    await pumpDesignFrame(
      tester,
      Scaffold(
        body: IncomingCallView(
          identity: const CallerIdentity(
            peerMxid: _peer,
            name: 'Name Surname',
            trustworkId: '420 776 836 170',
            isContact: false,
            isOutgoing: false,
            business: _acme,
          ),
          onDecline: () {},
          onAnswer: () {},
        ),
      ),
      frame: const Size(393, 852),
    );

    expect(find.byKey(const Key('CallerHeaderBusinessLogo')), findsOneWidget);
    expect(find.text('Long Company Name'), findsOneWidget);
    expect(find.text('We fix bikes'), findsOneWidget);
    expect(find.text('Calling by:'), findsOneWidget);
    expect(find.text('Name Surname'), findsOneWidget);
    expect(find.text('TRUSTWORK ID: 420 776 836 170'), findsOneWidget);
    expect(
      find.byKey(const Key('CallerHeaderNotContactBadge')),
      findsOneWidget,
    );
    // Company first, then the person.
    final company = tester.getTopLeft(find.text('Long Company Name'));
    final person = tester.getTopLeft(find.text('Name Surname'));
    expect(person.dy, greaterThan(company.dy));
  });

  testWidgets('a personal call has no company block', (tester) async {
    await pumpDesignFrame(
      tester,
      Scaffold(
        body: IncomingCallView(
          identity: const CallerIdentity(
            peerMxid: _peer,
            name: 'Name Surname',
            trustworkId: '420 776 836 170',
            isContact: false,
            isOutgoing: false,
          ),
          onDecline: () {},
          onAnswer: () {},
        ),
      ),
      frame: const Size(393, 852),
    );

    expect(find.byKey(const Key('CallerHeaderBusinessLogo')), findsNothing);
    expect(find.text('Calling by:'), findsNothing);
  });

  group('ContactsCache', () {
    test('restores business contacts next to the names', () async {
      final cache = await _cache(
        contacts: {_peer: 'Name Surname', '@u420100000002:s': 'Plain'},
        businesses: {_peer: _acme},
      );

      expect(cache.business(_peer), _acme);
      expect(cache.business('@u420100000002:s'), isNull);
      expect(cache.business('@stranger:s'), isNull);
    });

    test('a names-only cache from an older build still loads', () async {
      SharedPreferences.setMockInitialValues({
        ContactsCache.storageKey: jsonEncode({_peer: 'Name Surname'}),
      });
      final cache = ContactsCache()
        ..loadFromStore(await SharedPreferences.getInstance());

      expect(cache.isContact(_peer), isTrue);
      expect(cache.business(_peer), isNull);
    });

    test('a corrupt business entry is dropped, the rest kept', () async {
      SharedPreferences.setMockInitialValues({
        ContactsCache.storageKey: jsonEncode({_peer: 'Name Surname'}),
        ContactsCache.businessStorageKey: jsonEncode({
          _peer: _acme.toJson(),
          '@u420100000002:s': {'name': 'no id'},
        }),
      });
      final cache = ContactsCache()
        ..loadFromStore(await SharedPreferences.getInstance());

      expect(cache.business(_peer), _acme);
      expect(cache.business('@u420100000002:s'), isNull);
    });
  });
}
