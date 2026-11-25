import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/utils/business/business_accounts_service.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import '../utils/trustwork_test_helpers.dart';

Map<String, dynamic> accountJson(
  int id,
  String name, {
  String status = 'approved',
  String myRole = 'regular',
  String myStatus = 'joined',
  bool isActive = false,
}) => <String, dynamic>{
  'id': id,
  'name': name,
  'description': null,
  'logo_url': null,
  'status': status,
  'my_role': myRole,
  'my_status': myStatus,
  'is_active': isActive,
  'member_count': 2,
  'created_at': '2026-11-25T10:00:00Z',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<Map<String, dynamic>> accounts;
  late List<String> requests;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    mockSecureStorage();
    requests = [];
    accounts = [
      accountJson(1, 'Admin Co', myRole: 'admin'),
      accountJson(2, 'Pending Co', status: 'pending', myRole: 'admin'),
      accountJson(3, 'Inviting Co', myStatus: 'invited'),
      accountJson(4, 'Rejected Co', status: 'rejected', myRole: 'admin'),
    ];
    TrustworkApiService.instance.dio.httpClientAdapter = MockAdapter((
      options,
    ) async {
      requests.add('${options.method} ${options.path}');
      if (options.path.endsWith('/activate')) {
        final id = int.parse(options.path.split('/')[2]);
        for (final account in accounts) {
          account['is_active'] = account['id'] == id;
        }
        return jsonBody(200, accounts.firstWhere((a) => a['id'] == id));
      }
      if (options.path.endsWith('/deactivate')) {
        for (final account in accounts) {
          account['is_active'] = false;
        }
        return jsonBody(204, '');
      }
      return jsonBody(200, accounts);
    });
  });

  test('sorts accounts into linked, invitations and usable', () async {
    final service = BusinessAccountsService.forTesting();

    await service.refresh();

    expect(service.linked.map((a) => a.id), [1, 2, 4]);
    expect(service.invitations.map((a) => a.id), [3]);
    // Only a joined membership in an approved account can be switched into.
    expect(service.usable.map((a) => a.id), [1]);
    expect(service.active, isNull);
    expect(BusinessAccountsService.isAdmin(service.findById(1)!), isTrue);
    expect(BusinessAccountsService.isAdmin(service.findById(3)!), isFalse);
    expect(service.findById(99), isNull);
  });

  test('activate and deactivate follow the server and notify', () async {
    final service = BusinessAccountsService.forTesting();
    await service.refresh();
    var notified = 0;
    service.accounts.addListener(() => notified++);

    await service.activate(1);

    expect(service.active?.id, 1);
    expect(requests, contains('POST /business-accounts/1/activate'));
    expect(notified, 1);

    await service.deactivate();

    expect(service.active, isNull);
    expect(requests, contains('POST /business-accounts/deactivate'));
    expect(notified, 2);
  });

  test('clear forgets the accounts', () async {
    final service = BusinessAccountsService.forTesting();
    await service.refresh();

    service.clear();

    expect(service.accounts.value, isEmpty);
    expect(service.active, isNull);
  });

  group('responses out of order', () {
    // One gate per GET /business-accounts, in request order; each returns
    // what its completer is completed with.
    late List<Completer<List<Map<String, dynamic>>>> gates;

    setUp(() {
      gates = [];
      TrustworkApiService.instance.dio.httpClientAdapter = MockAdapter((
        options,
      ) async {
        final gate = Completer<List<Map<String, dynamic>>>();
        gates.add(gate);
        return jsonBody(200, await gate.future);
      });
    });

    Future<void> requestsStarted(int count) async {
      while (gates.length < count) {
        await Future<void>.delayed(Duration.zero);
      }
    }

    test('an older response does not overwrite a newer one', () async {
      final service = BusinessAccountsService.forTesting();
      final older = service.refresh();
      await requestsStarted(1);
      final newer = service.refresh();
      await requestsStarted(2);

      gates[1].complete([accountJson(1, 'Admin Co', isActive: true)]);
      await newer;
      gates[0].complete([accountJson(1, 'Admin Co')]);
      await older;

      // The switch the newer response reported is still what is shown.
      expect(service.active?.id, 1);
    });

    test('an older response still lands when the newer one fails', () async {
      final service = BusinessAccountsService.forTesting();
      final older = service.refresh();
      await requestsStarted(1);
      final newer = service.refresh();
      await requestsStarted(2);

      gates[1].completeError(StateError('offline'));
      await expectLater(newer, throwsA(anything));
      gates[0].complete([accountJson(1, 'Admin Co', isActive: true)]);
      await older;

      expect(service.active?.id, 1);
    });

    test('clear drops a refresh that is still on its way', () async {
      final service = BusinessAccountsService.forTesting();
      final inFlight = service.refresh();
      await requestsStarted(1);

      service.clear();
      gates[0].complete([accountJson(1, 'Previous user Co', isActive: true)]);
      await inFlight;

      expect(service.accounts.value, isEmpty);
    });
  });

  test('the last list survives a restart, until logout', () async {
    final store = await SharedPreferences.getInstance();
    final first = BusinessAccountsService.forTesting()..loadFromStore(store);
    await first.activate(1);

    // Next launch, before (or without) a successful fetch.
    final second = BusinessAccountsService.forTesting()..loadFromStore(store);
    expect(second.active?.id, 1);
    expect(second.linked.map((a) => a.id), [1, 2, 4]);

    second.clear();
    final third = BusinessAccountsService.forTesting()..loadFromStore(store);
    expect(third.accounts.value, isEmpty);
  });

  test('an unreadable stored list is dropped', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      BusinessAccountsService.storageKey: '{"not": "a list"}',
    });
    final store = await SharedPreferences.getInstance();

    final service = BusinessAccountsService.forTesting()..loadFromStore(store);

    expect(service.accounts.value, isEmpty);
    await Future<void>.delayed(Duration.zero);
    expect(store.getString(BusinessAccountsService.storageKey), isNull);
  });

  test('refreshWithRetry tries again after a failure', () async {
    var calls = 0;
    TrustworkApiService.instance.dio.httpClientAdapter = MockAdapter((
      options,
    ) async {
      calls++;
      if (calls == 1) return jsonBody(503, {'detail': 'down'});
      return jsonBody(200, [accountJson(1, 'Admin Co', isActive: true)]);
    });
    final service = BusinessAccountsService.forTesting();

    await service.refreshWithRetry(delays: const [Duration.zero]);

    expect(calls, 2);
    expect(service.active?.id, 1);
  });

  test('refreshWithRetry gives up quietly', () async {
    TrustworkApiService.instance.dio.httpClientAdapter = MockAdapter(
      (options) async => jsonBody(503, {'detail': 'down'}),
    );
    final service = BusinessAccountsService.forTesting();

    await service.refreshWithRetry(delays: const [Duration.zero]);

    expect(service.accounts.value, isEmpty);
  });

  group('updateBusinessAccount', () {
    late List<Object?> bodies;

    setUp(() {
      bodies = [];
      TrustworkApiService.instance.dio.httpClientAdapter = MockAdapter((
        options,
      ) async {
        bodies.add(options.data);
        return jsonBody(200, {
          ...accountJson(1, 'Admin Co', myRole: 'admin'),
          'pending_changes': {
            'name': 'Admin Co',
            'description': null,
            'logo_url': null,
          },
        });
      });
    });

    test('sends only what changed', () async {
      await TrustworkApiService.instance.updateBusinessAccount(
        1,
        name: 'New name',
      );
      expect(bodies.single, {'name': 'New name'});
    });

    test('removeLogo sends an explicit null', () async {
      final updated = await TrustworkApiService.instance.updateBusinessAccount(
        1,
        removeLogo: true,
      );
      expect(bodies.single, {'logo_url': null});
      // The staged change comes back parsed.
      expect(updated.pendingChanges?.name, 'Admin Co');
      expect(updated.pendingChanges?.logoUrl, isNull);
    });

    test('a new logo is sent as its mxc URI', () async {
      await TrustworkApiService.instance.updateBusinessAccount(
        1,
        logoUrl: 'mxc://server/new',
      );
      expect(bodies.single, {'logo_url': 'mxc://server/new'});
    });
  });
}
