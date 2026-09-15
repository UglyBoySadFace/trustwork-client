import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/pages/data_sharing/data_sharing_approval_card.dart';
import 'package:fluffychat/pages/dialer/view_model/caller_identity_view_model.dart';
import 'package:fluffychat/pages/dialer/widgets/call_screen_layout.dart';
import 'package:fluffychat/pages/dialer/widgets/caller_header.dart';
import 'package:fluffychat/utils/data_sharing/shareable_field.dart';
import 'package:fluffychat/widgets/layouts/trustwork_background.dart';
import 'package:fluffychat/widgets/trustwork/call_button.dart';
import 'golden_harness.dart';

const callConsentFrame = Size(393, 852);
const shareSectionFrame = Size(350, 322);

/// The design's request: address (full address, on) + age (adult or minor,
/// off). Address defaults are cumulative (plan 11), so every lower level is
/// requested and on too.
Widget consentCard() => DataSharingApprovalCard(
  fields: const [
    ShareableField.country,
    ShareableField.state,
    ShareableField.street,
    ShareableField.streetFull,
    ShareableField.isAdult,
  ],
  defaults: const {
    ShareableField.country: true,
    ShareableField.state: true,
    ShareableField.street: true,
    ShareableField.streetFull: true,
  },
  onShare: (_) async => null,
  onDecline: () async {},
);

/// Dark-3 / Light-4: outgoing call ringing at a stranger, composed the way
/// `dialer.dart` builds it (`CallScreenLayout` with the card in
/// `belowHeader`, a single hang-up button while the invite is out).
Future<void> callConsentGoldenTest(
  WidgetTester tester, {
  required String slug,
  required Brightness brightness,
}) async {
  tester.view.padding = const FakeViewPadding(top: 100, bottom: 68);
  await pumpDesignFrame(
    tester,
    Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: TrustworkBackground()),
          Positioned.fill(
            child: CallScreenLayout(
              onMinimize: () {},
              header: const CallerHeader(
                identity: CallerIdentity(
                  peerMxid: '@u420608013041:trustwork.onmatrix.chat',
                  name: '420 608 013 041',
                  trustworkId: '420 608 013 041',
                  isContact: false,
                  isOutgoing: true,
                ),
                status: CallerHeaderStatus.ringing,
                animateRinging: false,
              ),
              belowHeader: [
                Padding(
                  padding: const EdgeInsets.only(
                    top: DataSharingApprovalCard.callScreenTopGap,
                  ),
                  child: consentCard(),
                ),
              ],
              controls: CallButton(
                kind: CallButtonKind.refuse,
                caption: 'Decline',
                onPressed: () {},
              ),
            ),
          ),
        ],
      ),
    ),
    frame: callConsentFrame,
    brightness: brightness,
  );
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/$slug.png'),
  );
}

/// SHARE_section fragments: the card alone at the fragment frame size.
/// [declineHot] holds a press on "Decline & end call" (77:1063, red tone).
Future<void> shareSectionGoldenTest(
  WidgetTester tester, {
  required String slug,
  required Brightness brightness,
  bool declineHot = false,
}) async {
  await pumpDesignFrame(
    tester,
    Scaffold(body: consentCard()),
    frame: shareSectionFrame,
    brightness: brightness,
  );
  TestGesture? gesture;
  if (declineHot) {
    gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('DataSharingApprovalCardDecline'))),
    );
    await tester.pump(const Duration(milliseconds: 400));
  }
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/$slug.png'),
  );
  await gesture?.cancel();
  await tester.pumpAndSettle();
}
