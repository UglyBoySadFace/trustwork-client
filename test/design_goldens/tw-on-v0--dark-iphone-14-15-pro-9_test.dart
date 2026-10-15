// ignore_for_file: file_names

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/pages/contact_info/contact_info_page.dart';
import '../utils/test_client.dart';
import 'contact_info_goldens.dart';

/// Dark-9 "Contact information" with the "less" chip: here RECENTS is
/// expanded (View All tapped), so all 7 rows and "Show less" show.
///
/// Expected differences from the design PNG:
/// - 7 rows + "Show less" instead of the 5 rows of the frame (the frame only
///   differs from Dark-7 by the chip style);
/// - call rows preview time and duration (design: placeholder message);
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

  testWidgets('tw-on-v0--dark-iphone-14-15-pro-9', (tester) async {
    await contactInfoGoldenTest(
      tester,
      client,
      slug: 'tw-on-v0--dark-iphone-14-15-pro-9',
      mode: ContactInfoMode.contact,
      prepare: (tester) async {
        await tester.tap(find.byKey(const Key('ContactInfoRecentsToggle')));
        await tester.pump();
      },
    );
  });
}
