import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/pages/new_private_chat/new_private_chat.dart';
import 'package:fluffychat/utils/contacts/contacts_cache.dart';
import 'package:fluffychat/widgets/matrix.dart';
import '../design_goldens/golden_harness.dart';
import '../utils/test_client.dart';
import '../utils/trustwork_test_helpers.dart';

void main() {
  late Client client;

  setUpAll(() async {
    client = await prepareTestClient(loggedIn: true);
  });

  testWidgets('new chat offers a group, an unknown Trustwork ID and contacts', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      ContactsCache.storageKey: jsonEncode(<String, String>{
        '@u420111222333:s': 'Zuzana Nová',
        '@u420444555666:s': 'Adam Cipro',
      }),
    });
    final prefs = await tester.runAsync(SharedPreferences.getInstance);
    final matrixState = TestMatrixState(client: client, store: prefs)
      ..contactsCache.loadFromStore(prefs!);
    await pumpDesignFrame(
      tester,
      Provider<MatrixState>.value(
        value: matrixState,
        child: const NewPrivateChat(),
      ),
      frame: const Size(393, 852),
    );

    expect(find.text('Create group'), findsOneWidget);
    expect(
      find.text('Start a chat with an unknown Trustwork ID'),
      findsOneWidget,
    );
    expect(find.text('Share invite link'), findsNothing);
    expect(find.text('Scan QR code'), findsNothing);

    // Contacts, A to Z, with their Trustwork number.
    final adam = tester.getTopLeft(find.text('Adam Cipro'));
    final zuzana = tester.getTopLeft(find.text('Zuzana Nová'));
    expect(adam.dy, lessThan(zuzana.dy));
    expect(find.text('420 444 555 666'), findsOneWidget);
  });
}
