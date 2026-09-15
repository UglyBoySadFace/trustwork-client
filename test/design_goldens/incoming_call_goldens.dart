import 'package:flutter/material.dart';

import 'package:api_client/api_client.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/pages/dialer/view_model/caller_identity_view_model.dart';
import 'package:fluffychat/pages/dialer/widgets/incoming_call_view.dart';
import 'package:fluffychat/widgets/layouts/trustwork_background.dart';
import 'golden_harness.dart';

const incomingCallFrame = Size(393, 852);

/// Dark-2 / Light-3: an incoming call from a stranger who has a pending
/// request ("Unknown Withlongname") and shares age + region, composed the way
/// `dialer.dart` stacks it (gradient under [IncomingCallView]).
Future<void> incomingCallGoldenTest(
  WidgetTester tester, {
  required String slug,
  required Brightness brightness,
}) async {
  // Status bar (50) and home indicator (34) insets, in physical pixels.
  tester.view.padding = const FakeViewPadding(top: 100, bottom: 68);
  await pumpDesignFrame(
    tester,
    Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: TrustworkBackground()),
          Positioned.fill(
            child: IncomingCallView(
              identity: const CallerIdentity(
                peerMxid: '@u420776836170:trustwork.onmatrix.chat',
                name: 'Unknown Withlongname',
                trustworkId: '420 776 836 170',
                isContact: false,
                isOutgoing: false,
              ),
              sharedData: SharedData(
                (b) => b
                  ..fullAge = 47
                  ..state = 'Smíchov',
              ),
              onDecline: () {},
              onAnswer: () {},
              onRequestInfo: () {},
              // Gated off for strangers (C2 (a)).
              onMessage: () {},
              onMinimize: () {},
            ),
          ),
        ],
      ),
    ),
    frame: incomingCallFrame,
    brightness: brightness,
  );
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/$slug.png'),
  );
}
