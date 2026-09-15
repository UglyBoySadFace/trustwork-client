import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/pages/dialer/view_model/caller_identity_view_model.dart';
import 'package:fluffychat/pages/dialer/view_model/post_call_summary_view_model.dart';
import 'package:fluffychat/pages/dialer/widgets/declined_banner.dart';
import 'package:fluffychat/pages/dialer/widgets/post_call_summary.dart';
import 'package:fluffychat/utils/data_sharing/shareable_field.dart';
import 'package:fluffychat/widgets/layouts/trustwork_background.dart';
import 'golden_harness.dart';

const postCallSummaryFrame = Size(393, 852);
const declinedBannerFrame = Size(350, 46);

/// Dark-4 / Light-6: the requester's ended call-to-connect call after the
/// other side declined the address request, composed the way `dialer.dart`
/// stacks it (gradient under [PostCallSummary]).
Future<void> postCallSummaryGoldenTest(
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
            child: PostCallSummary(
              identity: const CallerIdentity(
                peerMxid: '@u420776836170:trustwork.onmatrix.chat',
                name: 'Unknown Withlongname',
                trustworkId: '420 776 836 170',
                isContact: false,
                isOutgoing: false,
              ),
              declinedFields: const [
                ShareableField.country,
                ShareableField.state,
                ShareableField.street,
                ShareableField.streetFull,
              ],
              country: 'Czech Republic',
              createViewModel: () => PostCallSummaryViewModel(
                isContact: false,
                loadRequestId: () async => 42,
                block: (_) async {},
                onClose: () {},
              ),
            ),
          ),
        ],
      ),
    ),
    frame: postCallSummaryFrame,
    brightness: brightness,
  );
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/$slug.png'),
  );
}

/// WHAT IS SHARED HEAD: the banner alone at 350x46.
Future<void> declinedBannerGoldenTest(
  WidgetTester tester, {
  required String slug,
  required Brightness brightness,
}) async {
  await pumpDesignFrame(
    tester,
    const Scaffold(body: DeclinedBanner(fields: [ShareableField.streetFull])),
    frame: declinedBannerFrame,
    brightness: brightness,
  );
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/$slug.png'),
  );
}
