// ignore_for_file: file_names

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/pages/contact_info/contact_info_page.dart';
import '../utils/test_client.dart';
import 'contact_info_goldens.dart';

/// Dark-6 "Last call information" with ADDRESS / AGE expanded ("more"
/// tapped, chip now reads "less").
///
/// Expected differences from the design PNG:
/// - the frame shows the collapsed state with a + circle; this golden shows
///   the expanded state (the + / x circles are drawn as more / less chips);
/// - date heading uses the en locale (10/8/2026; cs gives 8. 10. 2026);
/// - no bottom nav: like every sub-page, the tab bar hides (design shows it);
/// - rows are 62px (ContactListRow) vs ~76px, so the list ends higher;
///   avatars show initials (no photo); time labels are a fixed past date
///   ("Aug 20"), not "Yesterday"; flag emoji renders as a box; no status
///   bar; hand-authored icons.
void main() {
  late Client client;

  setUpAll(() async {
    client = await prepareTestClient(loggedIn: true);
  });

  testWidgets('tw-on-v0--dark-iphone-14-15-pro-6', (tester) async {
    await contactInfoGoldenTest(
      tester,
      client,
      slug: 'tw-on-v0--dark-iphone-14-15-pro-6',
      mode: ContactInfoMode.lastCall,
      prepare: (tester) async {
        await tester.tap(find.byKey(const Key('ContactInfoMoreLess')));
        await tester.pump();
      },
    );
  });
}
