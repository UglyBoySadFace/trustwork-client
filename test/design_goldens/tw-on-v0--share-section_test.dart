// ignore_for_file: file_names

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'call_consent_goldens.dart';

/// SHARE_section 77:1063: the consent card in the decline tone (a press is
/// held on "Decline & end call"). The fragment PNG draws the rows without
/// switches and on white; the golden keeps them, on the dark background.
void main() {
  testWidgets(
    'tw-on-v0--share-section',
    (tester) => shareSectionGoldenTest(
      tester,
      slug: 'tw-on-v0--share-section',
      brightness: Brightness.dark,
      declineHot: true,
    ),
  );
}
