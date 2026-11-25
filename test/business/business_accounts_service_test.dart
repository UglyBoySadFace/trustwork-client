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
}
