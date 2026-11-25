import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/pages/business_accounts/business_add_member_page.dart';
import 'package:fluffychat/utils/contacts/contacts_cache.dart';

const _server = 'trustwork.onmatrix.chat';
const _alice = '@u420776836170:$_server';
const _bob = '@u420100000002:$_server';
const _me = '@u420100000001:$_server';

Future<ContactsCache> _cache() async {
  SharedPreferences.setMockInitialValues({
    ContactsCache.storageKey: jsonEncode({
      _alice: 'Alice Novák',
      _bob: 'Bob Dvořák',
    }),
  });
  return ContactsCache()..loadFromStore(await SharedPreferences.getInstance());
}

List<String> _mxids(List<BusinessCandidate> candidates) => [
  for (final c in candidates) c.mxid,
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ContactsCache cache;

  setUp(() async => cache = await _cache());

  List<BusinessCandidate> search(
    String query, {
    Set<String> exclude = const {},
  }) => businessCandidates(
    contactsCache: cache,
    query: query,
    exclude: {_me, ...exclude},
    serverName: _server,
  );

  test('an empty query lists every contact, by name', () {
    final result = search('');

    expect(_mxids(result), [_alice, _bob]);
    expect(result.first.label, 'Alice Novák');
  });

  test('matches a contact by part of the name', () {
    expect(_mxids(search('dvo')), [_bob]);
  });

  test('matches a contact by the Trustwork ID as it is displayed', () {
    // Shown as "420 776 836 170": typing it with spaces must still find Alice.
    expect(_mxids(search('776 836')), [_alice]);
  });

  test('people already in the account are not offered again', () {
    expect(_mxids(search('', exclude: {_alice})), [_bob]);
  });

  test('a full Trustwork ID of a non-contact is offered without a name', () {
    final result = search('420 555 444 333');

    expect(result, hasLength(1));
    expect(result.single.mxid, '@u420555444333:$_server');
    expect(result.single.name, isNull);
    expect(result.single.label, '420 555 444 333');
  });

  test('a full Trustwork ID of a contact resolves to that contact once', () {
    final result = search('420776836170');

    expect(_mxids(result), [_alice]);
    expect(result.single.name, 'Alice Novák');
  });

  test('my own ID is never offered', () {
    expect(search('420 100 000 001'), isEmpty);
  });

  test('a partial number that matches nobody offers nothing', () {
    expect(search('999'), isEmpty);
  });
}
