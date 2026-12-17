import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:api_client/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix/matrix.dart';
// ignore: implementation_imports
import 'package:matrix/src/voip/models/call_options.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/data_sharing/data_sharing_approval_card.dart';
import 'package:fluffychat/pages/dialer/dialer.dart';
import 'package:fluffychat/utils/contacts/contacts_cache.dart';
import 'package:fluffychat/utils/data_sharing/data_sharing_service.dart';
import 'package:fluffychat/utils/data_sharing/shareable_field.dart';
import 'package:fluffychat/utils/data_sharing/sharing_preferences_cache.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/widgets/matrix.dart';
import '../../utils/fake_call_to_connect_voip.dart';
import '../../utils/test_client.dart';
import '../../utils/trustwork_test_helpers.dart';

/// The call screen in a contact-request delivery room: not a direct chat, so
/// `directChatMatrixID` is null and the peer comes from the call.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const peer = '@u420776836170:server';
  final sharesCard = find.byKey(const Key('CallerSharesCard'));
  const wakelockChannel =
      'dev.flutter.pigeon.wakelock_plus_platform_interface.WakelockPlusApi.toggle';

  late Client client;
  late StreamController<ToDeviceEvent> toDevice;
  late DataSharingService service;
  late DateTime now;
  late List<Map<String, dynamic>> approvals;
  var n = 0;

  setUpAll(() async {
    client = await prepareTestClient(loggedIn: true);
  });

  setUp(() {
    mockSecureStorage();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(
          wakelockChannel,
          (_) async => const StandardMessageCodec().encodeMessage([null]),
        );
    toDevice = StreamController.broadcast();
    now = DateTime(2026, 12, 17, 12);
    service = DataSharingService.forTesting(
      toDeviceEvents: toDevice.stream,
      ownUserId: client.userID!,
      sendOverride: (_, _, _) async {},
      fetchOverride: (_) async => SharedData((b) => b..fullAge = 34),
      now: () => now,
    );
    addTearDown(service.dispose);
    addTearDown(toDevice.close);
    approvals = [];
    TrustworkApiService.instance.dio.httpClientAdapter = MockAdapter((
      options,
    ) async {
      if (options.path.endsWith('/data-sharing/approve')) {
        approvals.add(decodeRequestBody(options.data));
        return jsonBody(200, {'token': 't'});
      }
      if (options.path.contains('/sharing-preferences')) {
        return jsonBody(404, {'detail': 'Not a contact'});
      }
      return jsonBody(200, const []);
    });
  });

  CallSession newCall(CallDirection direction) {
    final call = CallSession(
      CallOptions(
        callId: 'call${n++}',
        type: CallType.kVoice,
        dir: direction,
        room: Room(id: '!delivery$n:server', client: client),
        voip: FakeVoip(client),
        localPartyId: 'party',
        iceServers: const [],
      ),
    )..remoteUserId = peer;
    call.setCallState(
      direction == CallDirection.kIncoming
          ? CallState.kRinging
          : CallState.kInviteSent,
    );
    return call;
  }

  Future<void> share(WidgetTester tester, {String from = peer}) async {
    toDevice.add(
      ToDeviceEvent(
        sender: from,
        type: DataSharingService.eventTypeResponse,
        content: {'request_id': 'share${n++}', 'token': 't'},
      ),
    );
    // The service listens outside the test's fake clock.
    await tester.runAsync(pumpEventQueue);
    await tester.pump();
  }

  Future<void> pumpCall(
    WidgetTester tester,
    CallSession call, {
    Map<String, Object> stored = const {},
  }) async {
    SharedPreferences.setMockInitialValues(stored);
    final prefs = await tester.runAsync(SharedPreferences.getInstance);
    final matrix = TestMatrixState(client: client, store: prefs)
      ..contactsCache.loadFromStore(prefs!)
      ..dataSharingServices[client.clientName] = service;
    tester.view.physicalSize = const Size(393, 852) * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    // The call screen listens to the system back button through the router.
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Provider<MatrixState>.value(
            value: matrix,
            child: Calling(
              key: ValueKey(call.callId),
              call: call,
              callId: call.callId,
              client: client,
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      Builder(
        builder: (context) => MaterialApp.router(
          theme: FluffyThemes.buildTheme(context, Brightness.dark),
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    // Outlives the SDK's member lookups.
    await tester.pump(const Duration(seconds: 30));
  }

  testWidgets('a stranger can be asked for details, but not written to', (
    tester,
  ) async {
    await pumpCall(tester, newCall(CallDirection.kIncoming));
    expect(find.byKey(const Key('IncomingCallRequestInfo')), findsOneWidget);
    expect(find.text('Message'), findsNothing);
    await close(tester);
  });

  testWidgets('details shared before the call screen opened are shown', (
    tester,
  ) async {
    await share(tester);
    await pumpCall(tester, newCall(CallDirection.kIncoming));
    expect(sharesCard, findsOneWidget);
    await close(tester);
  });

  testWidgets('details shared while ringing are not shown on the next call', (
    tester,
  ) async {
    await pumpCall(tester, newCall(CallDirection.kIncoming));
    await share(tester);
    expect(sharesCard, findsOneWidget);

    await pumpCall(tester, newCall(CallDirection.kIncoming));
    expect(sharesCard, findsNothing);
    await close(tester);
  });

  testWidgets('details from a call a while ago are not shown', (tester) async {
    await share(tester);
    now = now.add(const Duration(minutes: 5));
    await pumpCall(tester, newCall(CallDirection.kIncoming));
    expect(sharesCard, findsNothing);
    await close(tester);
  });

  testWidgets('details from someone else are not shown', (tester) async {
    await share(tester, from: '@u420111222333:server');
    await pumpCall(tester, newCall(CallDirection.kIncoming));
    expect(sharesCard, findsNothing);
    await close(tester);
  });

  testWidgets('a stranger I call can ask me for details', (tester) async {
    await pumpCall(tester, newCall(CallDirection.kOutgoing));
    toDevice.add(
      ToDeviceEvent(
        sender: peer,
        type: DataSharingService.eventTypeRequest,
        content: {
          'request_id': 'ask${n++}',
          'fields': ['country'],
        },
      ),
    );
    await tester.runAsync(pumpEventQueue);
    await tester.pump();
    expect(find.byType(DataSharingApprovalCard), findsOneWidget);
    await close(tester);
  });

  /// What an outgoing call shares up front: the default is the country, a
  /// cached override for [peer] is the full age.
  Future<Map<String, dynamic>> sharedOnOutgoingCall(
    WidgetTester tester, {
    required Map<String, String> contacts,
  }) async {
    String flags(Set<ShareableField> on) => jsonEncode({
      for (final f in ShareableField.values) f.wireId: on.contains(f),
    });
    await pumpCall(
      tester,
      newCall(CallDirection.kOutgoing),
      stored: {
        ContactsCache.storageKey: jsonEncode(contacts),
        SharingPreferencesCache.storageKey: flags({ShareableField.country}),
        'tw_individual_sharing.$peer': flags({ShareableField.fullAge}),
      },
    );
    await tester.pump(const Duration(milliseconds: 100));
    await close(tester);
    return approvals.single;
  }

  testWidgets('calling a non-contact shares the defaults, not an old override', (
    tester,
  ) async {
    final shared = await sharedOnOutgoingCall(tester, contacts: const {});
    expect(shared['callee_matrix_id'], peer);
    expect(shared['approved_fields'], ['country']);
  });

  testWidgets('calling a contact shares their override', (tester) async {
    final shared = await sharedOnOutgoingCall(
      tester,
      contacts: const {peer: 'Bob'},
    );
    expect(shared['callee_matrix_id'], peer);
    expect(shared['approved_fields'], ['full_age']);
  });
}
