import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:matrix/matrix.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/widgets/matrix.dart';
import '../utils/test_client.dart';
import '../utils/trustwork_test_helpers.dart';

void main() {
  testWidgets('calls follow the new client after signing in again', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      AppSettings.noEncryptionWarningShown.key: true,
    });
    final dir = Directory.systemTemp.createTempSync('matrix_relogin_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => dir.path,
    );
    for (final name in [
      'FlutterWebRTC.Event',
      'com.llfbandit.app_links/events',
    ]) {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        MethodChannel(name),
        (_) async => null,
      );
    }
    // There is no SQLCipher in tests: without secure storage for its password
    // the database is not encrypted.
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
      (call) async => switch (call.arguments['key']) {
        'database_password' => throw MissingPluginException(),
        'tw_access_token' || 'tw_refresh_token' => 'token',
        _ => null,
      },
    );
    TrustworkApiService.instance.dio.httpClientAdapter = MockAdapter(
      (_) async => jsonBody(200, []),
    );
    await tester.runAsync(() async {
      final store = await AppSettings.init(loadWebConfigFile: false);
      final first = await prepareTestClient(loggedIn: true);
      final key = GlobalKey<MatrixState>();
      await tester.pumpWidget(
        MaterialApp(
          home: Matrix(
            key: key,
            clients: [first],
            store: store,
            child: const SizedBox(),
          ),
        ),
      );
      final matrix = key.currentState!;
      expect(matrix.voipPlugin!.voip.client, first);

      await first.logout();
      await Future<void>.delayed(const Duration(seconds: 1));
      expect(matrix.voipPlugin, isNull);

      final second = await http.runWithClient(
        matrix.getLoginClient,
        FakeMatrixApi.new,
      );
      expect(second, isNot(first));
      await second.checkHomeserver(Uri.parse('https://fakeserver.notexisting'));
      await second.login(
        LoginType.mLoginToken,
        identifier: AuthenticationUserIdentifier(user: '@alice:example.invalid'),
        password: '1234',
      );
      await Future<void>.delayed(const Duration(seconds: 1));
      expect(matrix.voipPlugin!.voip.client, second);

      await tester.pumpWidget(const SizedBox());
      await first.dispose();
      await second.dispose();
    });
  });
}
