import 'dart:async';

import 'package:api_client/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/pages/dialer/view_model/caller_identity_view_model.dart';
import 'package:fluffychat/utils/contacts/contacts_cache.dart';
import 'package:fluffychat/utils/extra_id_stamps.dart';

const _peer = '@u420776836170:trustwork.onmatrix.chat';

final _car = ExtraIdStamp(
  (b) => b
    ..number = 1
    ..extraId = '42020000000201'
    ..label = 'Selling my car'
    ..pictureUrl = 'mxc://trustwork.onmatrix.chat/car',
);

IncomingContactRequest _request(int id, {ExtraIdStamp? extraId}) =>
    IncomingContactRequest((b) {
      b
        ..id = id
        ..status = 'pending'
        ..createdAt = DateTime.utc(2026, 12, 7)
        ..requester.matrixUserId = _peer
        ..requester.displayName = 'Name Surname'
        ..requesterSharingPreferences.replace(SharingPreferences());
      if (extraId != null) b.extraId.replace(extraId);
    });

Future<ContactsCache> _cache() async {
  SharedPreferences.setMockInitialValues({});
  return ContactsCache()..loadFromStore(await SharedPreferences.getInstance());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CallerIdentityViewModel', () {
    test('a stranger who dialled my Extra ID carries it', () async {
      final vm = CallerIdentityViewModel(
        peerMxid: _peer,
        isOutgoing: false,
        contactsCache: await _cache(),
        fallbackName: 'room',
        loadIncomingRequests: () async => [_request(3, extraId: _car)],
      );
      addTearDown(vm.dispose);
      await pumpEventQueue();

      expect(vm.value.extraId, _car);
      expect(vm.value.name, 'Name Surname');
    });

    test('a call through my plain number has no Extra ID', () async {
      final vm = CallerIdentityViewModel(
        peerMxid: _peer,
        isOutgoing: false,
        contactsCache: await _cache(),
        fallbackName: 'room',
        loadIncomingRequests: () async => [_request(3)],
      );
      addTearDown(vm.dispose);
      await pumpEventQueue();

      expect(vm.value.extraId, isNull);
    });

    test('an outgoing call never shows one', () async {
      final vm = CallerIdentityViewModel(
        peerMxid: _peer,
        isOutgoing: true,
        contactsCache: await _cache(),
        fallbackName: 'room',
        loadIncomingRequests: () async => fail('outgoing needs no lookup'),
      );
      addTearDown(vm.dispose);
      await pumpEventQueue();

      expect(vm.value.extraId, isNull);
    });
  });

  group('ExtraIdStamps', () {
    test('keeps the stamps of the incoming requests by request id', () {
      final stamps = ExtraIdStamps()
        ..absorb([_request(3, extraId: _car), _request(4)]);

      expect(stamps[3], _car);
      expect(stamps[4], isNull);
      expect(stamps[null], isNull);

      stamps.absorb([_request(4)]);
      expect(stamps[3], isNull);
    });

    test(
      'concurrent refreshes share one fetch; failures keep the map',
      () async {
        var calls = 0;
        final gate = Completer<Iterable<IncomingContactRequest>>();
        final stamps = ExtraIdStamps(
          load: () {
            calls++;
            return gate.future;
          },
        );
        final first = stamps.refresh();
        final second = stamps.refresh();
        gate.complete([_request(3, extraId: _car)]);
        await Future.wait([first, second]);

        expect(calls, 1);
        expect(stamps[3], _car);

        final failing = ExtraIdStamps(load: () async => throw Exception('down'))
          ..value = {3: _car};
        await failing.refresh();
        expect(failing[3], _car);
      },
    );

    test('notifies only when the stamps change', () {
      var notified = 0;
      final stamps = ExtraIdStamps()..addListener(() => notified++);
      stamps.absorb([_request(3, extraId: _car)]);
      stamps.absorb([_request(3, extraId: _car)]);
      expect(notified, 1);
    });
  });
}
