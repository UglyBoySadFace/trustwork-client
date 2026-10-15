import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'trustwork_test_helpers.dart';

/// One device per user: the middleware answers a replaced session with
/// `401 {"detail": "session_replaced"}`.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final api = TrustworkApiService.instance;

  setUp(mockSecureStorage);

  Future<({bool replaced, bool expired})> captureEvents(
    Future<void> Function() action,
  ) async {
    var replaced = false;
    var expired = false;
    final subs = <StreamSubscription<void>>[
      api.onSessionReplaced.listen((_) => replaced = true),
      api.onAuthExpired.listen((_) => expired = true),
    ];
    await action();
    await Future<void>.delayed(Duration.zero);
    for (final s in subs) {
      await s.cancel();
    }
    return (replaced: replaced, expired: expired);
  }

  test('a replaced session fires onSessionReplaced and clears tokens', () async {
    api.dio.httpClientAdapter = MockAdapter((options) async {
      if (options.path.endsWith('/me')) {
        return jsonBody(401, {'detail': 'session_replaced'});
      }
      if (options.path.endsWith('/auth/refresh')) {
        return jsonBody(401, {'detail': 'session_replaced'});
      }
      return jsonBody(404, <String, dynamic>{});
    });

    final events = await captureEvents(() async {
      await expectLater(api.getMe(), throwsA(isA<DioException>()));
    });

    expect(events.replaced, isTrue);
    expect(events.expired, isTrue);
    expect(await api.getAccessToken(), isNull);
    expect(await api.getRefreshToken(), isNull);
  });

  test('an ordinary expiry does not claim another phone signed in', () async {
    api.dio.httpClientAdapter = MockAdapter((options) async {
      return jsonBody(401, {'detail': 'Refresh token expired'});
    });

    final events = await captureEvents(() async {
      await expectLater(api.getMe(), throwsA(isA<DioException>()));
    });

    expect(events.replaced, isFalse);
    expect(events.expired, isTrue);
  });

  test('logout ends the server session and clears tokens', () async {
    String? authHeader;
    api.dio.httpClientAdapter = MockAdapter((options) async {
      if (options.method == 'POST' && options.path.endsWith('/auth/logout')) {
        authHeader = options.headers['Authorization'] as String?;
        return ResponseBody.fromString('', 204);
      }
      return jsonBody(404, <String, dynamic>{});
    });

    await api.logout();

    expect(authHeader, 'Bearer fake-token');
    expect(await api.getAccessToken(), isNull);
    expect(await api.getRefreshToken(), isNull);
  });

  test('logout clears tokens even when the server is unreachable', () async {
    api.dio.httpClientAdapter = MockAdapter((options) async {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    });

    await api.logout();

    expect(await api.getAccessToken(), isNull);
  });

  test('Matrix logout after a replacement surfaces the reason', () async {
    api.dio.httpClientAdapter = MockAdapter((options) async {
      if (options.path.endsWith('/auth/refresh')) {
        return jsonBody(401, {'detail': 'session_replaced'});
      }
      return jsonBody(404, <String, dynamic>{});
    });

    final events = await captureEvents(api.handleMatrixLoggedOut);

    expect(events.replaced, isTrue);
    expect(await api.getRefreshToken(), isNull);
  });

  test('Matrix logout with a still-valid session drops it too', () async {
    var loggedOut = false;
    api.dio.httpClientAdapter = MockAdapter((options) async {
      if (options.path.endsWith('/auth/refresh')) {
        return jsonBody(200, {
          'access_token': 'new-access',
          'refresh_token': 'new-refresh',
          'token_type': 'bearer',
          'expires_in': 900,
        });
      }
      if (options.path.endsWith('/auth/logout')) {
        loggedOut = true;
        return ResponseBody.fromString('', 204);
      }
      return jsonBody(404, <String, dynamic>{});
    });

    final events = await captureEvents(api.handleMatrixLoggedOut);

    expect(events.replaced, isFalse);
    expect(loggedOut, isTrue);
    expect(await api.getRefreshToken(), isNull);
  });

  test('Matrix logout after a user logout does nothing', () async {
    var requests = 0;
    await api.clearTokens();
    api.dio.httpClientAdapter = MockAdapter((options) async {
      requests++;
      return jsonBody(404, <String, dynamic>{});
    });

    await api.handleMatrixLoggedOut();

    expect(requests, 0);
  });
}
