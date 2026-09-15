// ignore_for_file: file_names

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'call_consent_goldens.dart';

/// SHARE_section 68:870: the consent card in the info tone (dark). The
/// fragment PNG draws the rows without switches and on white.
void main() {
  testWidgets(
    'tw-on-v0--share-section-2',
    (tester) => shareSectionGoldenTest(
      tester,
      slug: 'tw-on-v0--share-section-2',
      brightness: Brightness.dark,
    ),
  );
}
