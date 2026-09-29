import 'dart:async';

import 'package:flutter/material.dart';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/chat/events/contact_request_bubble.dart';
import 'package:fluffychat/pages/chat/pending_request_action_bar.dart';
import 'package:fluffychat/pages/contact_requests/contact_request_data_sheet.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/trustwork/basic_button.dart';
import '../../utils/test_client.dart';
import '../../utils/trustwork_test_helpers.dart';

// FakeMatrixApi accepts arbitrary send/state PUTs for this room ID, which the
// accept flow needs (addToDirectChat + com.trustwork.contact_accepted event).
const _roomId = '!1234:fakeServer.notExisting';

/// The pending-request bar in the composer slot (CHAT_unknown, plan 21):
/// Accept / Decline / Block / Request more info for the target, sharing its
/// state with the request's card in the timeline.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Client client;
  late Room room;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await AppSettings.init(loadWebConfigFile: false);
    client = await prepareTestClient(loggedIn: true);
    room = Room(id: _roomId, client: client);
  });

  setUp(() {
    mockSecureStorage();
    ContactRequestActions.reset();
  });

  Event request({int? requestId = 5}) => Event(
    content: <String, dynamic>{
      'request_id': ?requestId,
      'requester_matrix_id': '@alice:server',
      'requester_display_name': 'Alice',
      'target_matrix_id': client.userID,
      'status': 'pending',
      'initial_message': 'Hi, it is me',
    },
    type: 'com.trustwork.contact_request',
    eventId: '\$request5',
    senderId: '@alice:server',
    originServerTs: DateTime(2025, 10, 23, 18, 56),
    room: room,
  );

  /// The card and the bar for the same [event], as the chat page lays them
  /// out: timeline above, composer slot (8px margin) at the bottom.
  Future<void> pumpBar(
    WidgetTester tester,
    Event event, {
    Brightness brightness = Brightness.dark,
  }) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final state = TestMatrixState(client: client, store: prefs)
      ..contactsCache.loadFromStore(prefs);
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Builder(
        builder: (context) => MaterialApp(
          theme: FluffyThemes.buildTheme(context, brightness),
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          home: Provider<MatrixState>.value(
            value: state,
            child: Scaffold(
              body: Column(
                children: [
                  Expanded(child: ContactRequestBubble(event: event)),
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    child: PendingRequestActionBar(request: event),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Frames for the middleware round trip (auth interceptors, a sheet's
  /// entrance) while a spinner keeps [WidgetTester.pumpAndSettle] busy.
  Future<void> pumpFrames(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  BasicButton pill(WidgetTester tester, String label) => tester.widget(
    find.ancestor(of: find.text(label), matching: find.byType(BasicButton)),
  );

  /// Serves the middleware: [onPost] answers the action, the rest (request
  /// count, contacts refresh, incoming list) get [incoming] / an empty list.
  List<String> mockApi({
    Future<ResponseBody> Function()? onPost,
    List<Object> incoming = const [],
  }) {
    final posts = <String>[];
    TrustworkApiService.instance.dio.httpClientAdapter = MockAdapter((
      options,
    ) async {
      if (options.method == 'POST') {
        posts.add(options.path);
        if (onPost != null) return onPost();
        return jsonBody(200, <String, dynamic>{
          'matrix_user_id': '@alice:server',
          'display_name': 'Alice',
        });
      }
      if (options.path.endsWith('/contacts/requests/incoming')) {
        return jsonBody(200, incoming);
      }
      return jsonBody(200, <Object>[]);
    });
    return posts;
  }

  for (final brightness in Brightness.values) {
    testWidgets('layout: text row over the decline / accept pills '
        '($brightness)', (tester) async {
      await pumpBar(tester, request(), brightness: brightness);
      final tokens = TrustworkTokens.of(
        tester.element(find.byType(PendingRequestActionBar)),
      );

      final accept = find.text('Accept');
      final decline = find.text('Decline');
      final block = find.text('Block');
      final info = find.text('Request more info');
      for (final finder in [accept, decline, block, info]) {
        expect(
          find.descendant(
            of: find.byType(PendingRequestActionBar),
            matching: finder,
          ),
          findsOneWidget,
        );
      }
      // Accept is the green primary pill, Decline the red one.
      expect(pill(tester, 'Accept').color, tokens.accept);
      expect(pill(tester, 'Decline').color, tokens.decline);
      expect(pill(tester, 'Accept').showIcon, isFalse);
      // Decline / Accept left to right, as on the call screen, in a 48pt
      // band at the bottom; the text row above it.
      final acceptBox = tester.getRect(
        find.ancestor(of: accept, matching: find.byType(BasicButton)),
      );
      final declineBox = tester.getRect(
        find.ancestor(of: decline, matching: find.byType(BasicButton)),
      );
      expect(declineBox.left, 16);
      expect(acceptBox.right, 393 - 16);
      expect(acceptBox.left - declineBox.right, PendingRequestActionBar.gap);
      expect(acceptBox.width, declineBox.width);
      final barBox = tester.getRect(find.byType(PendingRequestActionBar));
      expect(
        barBox.height,
        PendingRequestActionBar.textRowHeight +
            PendingRequestActionBar.rowHeight,
      );
      expect(barBox.bottom - acceptBox.center.dy, 24);
      expect(tester.getCenter(info).dx, lessThan(tester.getCenter(block).dx));
      expect(tester.getCenter(info).dy, lessThan(acceptBox.top));
      expect(tester.getCenter(block).dy, lessThan(acceptBox.top));
      // Block reads red, Request more info blue.
      final blockStyle = tester.widget<TextButton>(
        find.ancestor(of: block, matching: find.byType(TextButton)),
      );
      expect(blockStyle.style!.foregroundColor!.resolve({}), tokens.decline);
    });
  }

  testWidgets('accept: pills disabled with a spinner while in flight, then '
      'the bar empties and the card keeps the outcome', (tester) async {
    final response = Completer<ResponseBody>();
    final posts = mockApi(onPost: () => response.future);
    await pumpBar(tester, request());

    await tester.tap(find.text('Accept'));
    // The spinner keeps animating while the request hangs, so no settle.
    await pumpFrames(tester);
    expect(posts, ['/contacts/requests/5/accept']);
    expect(pill(tester, 'Accept').onPressed, isNull);
    expect(pill(tester, 'Decline').onPressed, isNull);
    expect(pill(tester, 'Accept').showIcon, isTrue);
    expect(
      find.descendant(
        of: find.ancestor(
          of: find.text('Accept'),
          matching: find.byType(BasicButton),
        ),
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );
    expect(
      tester
          .widget<TextButton>(
            find.ancestor(
              of: find.text('Block'),
              matching: find.byType(TextButton),
            ),
          )
          .onPressed,
      isNull,
    );

    response.complete(
      jsonBody(200, <String, dynamic>{
        'matrix_user_id': '@alice:server',
        'display_name': 'Alice',
      }),
    );
    await tester.pumpAndSettle();
    expect(posts, ['/contacts/requests/5/accept']);
    expect(find.text('Accept'), findsNothing);
    expect(find.text('Request more info'), findsNothing);
    expect(find.text('You accepted this request.'), findsOneWidget);
  });

  testWidgets('decline posts to the decline endpoint and resolves', (
    tester,
  ) async {
    final posts = mockApi(
      onPost: () async => jsonBody(200, <String, Object>{}),
    );
    await pumpBar(tester, request());

    await tester.tap(find.text('Decline'));
    await tester.pumpAndSettle();

    expect(posts, ['/contacts/requests/5/decline']);
    expect(find.text('You declined this request.'), findsOneWidget);
    expect(find.text('Decline'), findsNothing);
  });

  testWidgets('block posts to the block endpoint and resolves', (tester) async {
    final posts = mockApi(
      onPost: () async => jsonBody(200, <String, Object>{}),
    );
    await pumpBar(tester, request());

    await tester.tap(find.text('Block'));
    await tester.pumpAndSettle();

    expect(posts, ['/contacts/requests/5/block']);
    expect(find.text('You blocked this requester.'), findsOneWidget);
    expect(find.text('Block'), findsNothing);
  });

  testWidgets('a failing action shows a snackbar and keeps the bar', (
    tester,
  ) async {
    mockApi(
      onPost: () async =>
          jsonBody(500, <String, dynamic>{'detail': 'server broke'}),
    );
    await pumpBar(tester, request());

    await tester.tap(find.text('Block'));
    await tester.pumpAndSettle();

    expect(find.text('server broke'), findsOneWidget);
    expect(pill(tester, 'Accept').onPressed, isNotNull);
    expect(find.text('You blocked this requester.'), findsNothing);
  });

  testWidgets('request more info opens the data sheet for the request', (
    tester,
  ) async {
    final posts = mockApi(
      incoming: [
        <String, dynamic>{
          'id': 5,
          'status': 'pending',
          'created_at': '2025-10-23T18:56:00Z',
          'requester': <String, dynamic>{
            'matrix_user_id': '@alice:server',
            'display_name': 'Alice',
          },
          'requester_sharing_preferences': <String, dynamic>{
            'share_country': true,
          },
        },
      ],
    );
    await pumpBar(tester, request());

    await tester.tap(find.text('Request more info'));
    // The bar's spinner runs for as long as the sheet is open.
    await pumpFrames(tester);

    expect(find.byType(ContactRequestDataSheet), findsOneWidget);
    expect(posts, isEmpty);
    expect(find.text('Request more info'), findsNothing);
    expect(pill(tester, 'Accept').onPressed, isNull);
  });

  testWidgets('request more info on an unknown request says so', (
    tester,
  ) async {
    mockApi();
    await pumpBar(tester, request());

    await tester.tap(find.text('Request more info'));
    await tester.pumpAndSettle();

    expect(find.text('Request not found'), findsOneWidget);
    expect(find.byType(ContactRequestDataSheet), findsNothing);
    expect(find.text('Request more info'), findsOneWidget);
  });

  testWidgets('an event without request_id offers no actions', (tester) async {
    await pumpBar(tester, request(requestId: null));

    expect(find.text('Invalid contact request event.'), findsOneWidget);
    expect(find.byType(BasicButton), findsNothing);
    expect(tester.getSize(find.byType(PendingRequestActionBar)).height, 0);
  });
}
