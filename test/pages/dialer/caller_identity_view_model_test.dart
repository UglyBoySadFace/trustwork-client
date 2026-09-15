import 'dart:convert';

import 'package:api_client/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/pages/dialer/view_model/caller_identity_view_model.dart';
import 'package:fluffychat/utils/contacts/contacts_cache.dart';

const _stranger = '@u420776836170:trustwork.onmatrix.chat';
const _contact = '@u420111222333:trustwork.onmatrix.chat';

IncomingContactRequest _request(
  String requester,
  String name, {
  String status = 'pending',
}) => IncomingContactRequest(
  (b) => b
    ..id = 7
    ..status = status
    ..createdAt = DateTime.utc(2025, 8, 20)
    ..requester.matrixUserId = requester
    ..requester.displayName = name
    ..requesterSharingPreferences.replace(SharingPreferences()),
);

Future<ContactsCache> _cache(Map<String, String> contacts) async {
  SharedPreferences.setMockInitialValues({
    ContactsCache.storageKey: jsonEncode(contacts),
  });
  return ContactsCache()..loadFromStore(await SharedPreferences.getInstance());
}

void main() {
  late ContactsCache cache;
  late int loads;

  setUp(() async {
    cache = await _cache({_contact: 'Alice Contact'});
    loads = 0;
  });

  CallerIdentityViewModel vm({
    required String peer,
    bool isOutgoing = false,
    IncomingContactRequestsLoader? loader,
  }) => CallerIdentityViewModel(
    peerMxid: peer,
    isOutgoing: isOutgoing,
    contactsCache: cache,
    fallbackName: 'Room',
    loadIncomingRequests: () async {
      loads++;
      return loader == null ? const <IncomingContactRequest>[] : loader();
    },
  );

  test('incoming stranger: name from the matching incoming request', () async {
    final model = vm(
      peer: _stranger,
      loader: () async => [
        _request('@u999:trustwork.onmatrix.chat', 'Someone Else'),
        _request(_stranger, 'Jan Novák'),
      ],
    );
    expect(model.value.name, '420 776 836 170');
    expect(model.value.loading, isTrue);
    await pumpEventQueue();
    expect(model.value.name, 'Jan Novák');
    expect(model.value.loading, isFalse);
    expect(model.value.trustworkId, '420 776 836 170');
    expect(model.value.showTrustworkId, isTrue);
    expect(model.value.showNotContactBadge, isTrue);
    model.dispose();
  });

  test('prefers the pending request when several match', () async {
    final model = vm(
      peer: _stranger,
      loader: () async => [
        _request(_stranger, 'Old Name', status: 'declined'),
        _request(_stranger, 'Pending Name'),
      ],
    );
    await pumpEventQueue();
    expect(model.value.name, 'Pending Name');
    model.dispose();
  });

  test('no matching request falls back to the formatted ID', () async {
    final model = vm(
      peer: _stranger,
      loader: () async => [_request('@u1:trustwork.onmatrix.chat', 'Other')],
    );
    await pumpEventQueue();
    expect(model.value.name, '420 776 836 170');
    expect(model.value.showTrustworkId, isFalse);
    model.dispose();
  });

  test('lookup failure falls back to the formatted ID', () async {
    final model = vm(
      peer: _stranger,
      loader: () async => throw Exception('offline'),
    );
    await pumpEventQueue();
    expect(model.value.name, '420 776 836 170');
    expect(model.value.loading, isFalse);
    model.dispose();
  });

  test('outgoing to a stranger never resolves a name', () async {
    final model = vm(
      peer: _stranger,
      isOutgoing: true,
      loader: () async => [_request(_stranger, 'Jan Novák')],
    );
    await pumpEventQueue();
    expect(loads, 0);
    expect(model.value.name, '420 776 836 170');
    expect(model.value.showNotContactBadge, isFalse);
    model.refreshContactStatus();
    expect(model.value.name, '420 776 836 170');
    model.dispose();
  });

  test('contacts use the contacts cache label without a lookup', () async {
    final model = vm(peer: _contact);
    await pumpEventQueue();
    expect(loads, 0);
    expect(model.value.name, 'Alice Contact');
    expect(model.value.isContact, isTrue);
    expect(model.value.showNotContactBadge, isFalse);
    model.dispose();
  });

  test('looks up at most once per call', () async {
    final model = vm(
      peer: _stranger,
      loader: () async => [_request(_stranger, 'Jan Novák')],
    );
    await model.lookUpRequesterName();
    await model.lookUpRequesterName();
    await pumpEventQueue();
    expect(loads, 1);
    model.dispose();
  });

  test('refreshContactStatus picks up an accepted request', () async {
    final model = vm(
      peer: _stranger,
      loader: () async => [_request(_stranger, 'Jan Novák')],
    );
    await pumpEventQueue();
    cache = await _cache({_stranger: 'Jan Novák (contact)'});
    final refreshed = CallerIdentityViewModel(
      peerMxid: _stranger,
      isOutgoing: false,
      contactsCache: cache,
      fallbackName: 'Room',
      loadIncomingRequests: () async => const [],
    );
    expect(refreshed.value.isContact, isTrue);
    refreshed.dispose();

    // Same model instance, cache updated underneath.
    model.contactsCache.loadFromStore(await SharedPreferences.getInstance());
    model.refreshContactStatus();
    expect(model.value.isContact, isTrue);
    expect(model.value.name, 'Jan Novák (contact)');
    model.dispose();
  });

  test('no peer uses the room fallback name', () {
    final model = CallerIdentityViewModel(
      peerMxid: null,
      isOutgoing: false,
      contactsCache: cache,
      fallbackName: 'Group room',
      loadIncomingRequests: () async => const [],
    );
    expect(model.value.name, 'Group room');
    expect(model.value.isStranger, isFalse);
    model.dispose();
  });
}
