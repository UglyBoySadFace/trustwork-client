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
      'overlapping refreshes run one more fetch, newest list wins',
      () async {
        final gates = <Completer<Iterable<IncomingContactRequest>>>[];
        final stamps = ExtraIdStamps(
          load: () {
            gates.add(Completer());
            return gates.last.future;
          },
        );
        final first = stamps.refresh();
        // A burst of request cards while the first fetch runs...
        final second = stamps.refresh();
        final third = stamps.refresh();
        expect(gates, hasLength(1));

        gates[0].complete([_request(4)]);
        await pumpEventQueue();
        // ...costs exactly one more fetch, which sees the new request.
        expect(gates, hasLength(2));
        gates[1].complete([_request(3, extraId: _car)]);

        final results = await Future.wait([first, second, third]);
        expect(stamps[3], _car);
        for (final r in results) {
          expect(r!.map((x) => x.id), [3]);
        }
      },
    );

    test('a fetch that started earlier never overwrites a later one', () {
      final stamps = ExtraIdStamps();
      final older = stamps.ticket();
      final newer = stamps.ticket();

      expect(
        stamps.absorb([_request(3, extraId: _car)], ticket: newer),
        isTrue,
      );
      expect(stamps.absorb([_request(4)], ticket: older), isFalse);
      expect(stamps[3], _car);
    });

    test('a failed refresh keeps the map', () async {
      final stamps = ExtraIdStamps(load: () async => throw Exception('down'))
        ..value = {3: _car};
      expect(await stamps.refresh(), isNull);
      expect(stamps[3], _car);
    });

    test('clear (logout) also drops a fetch still in flight', () async {
      final gate = Completer<Iterable<IncomingContactRequest>>();
      final stamps = ExtraIdStamps(load: () => gate.future)..value = {3: _car};
      final running = stamps.refresh();
      stamps.clear();
      gate.complete([_request(3, extraId: _car)]);
      await running;

      expect(stamps.value, isEmpty);
    });

    test('notifies only when the stamps change', () {
      var notified = 0;
      final stamps = ExtraIdStamps()..addListener(() => notified++);
      stamps.absorb([_request(3, extraId: _car)]);
      stamps.absorb([_request(3, extraId: _car)]);
      expect(notified, 1);
    });
  });
}
