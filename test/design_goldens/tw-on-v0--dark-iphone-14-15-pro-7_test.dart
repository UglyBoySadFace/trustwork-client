// ignore_for_file: file_names

import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/pages/contact_info/contact_info_page.dart';
import '../utils/test_client.dart';
import 'contact_info_goldens.dart';

/// Dark-7 "Contact information": an accepted contact's page as opened from
/// the 1:1 chat header; ADDRESS / AGE open, RECENTS collapsed to 5 with
/// "View All (7)".
///
/// Expected differences from the design PNG:
/// - the ID-line chip reads "less" (Dark-9 style) instead of the x circle;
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

  testWidgets('tw-on-v0--dark-iphone-14-15-pro-7', (tester) async {
    await contactInfoGoldenTest(
      tester,
      client,
      slug: 'tw-on-v0--dark-iphone-14-15-pro-7',
      mode: ContactInfoMode.contact,
    );
  });
}
