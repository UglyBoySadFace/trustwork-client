// ignore_for_file: file_names

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'call_consent_goldens.dart';

/// SHARE_section 94:1902: the consent card in the info tone (light). The
/// fragment PNG draws the rows without switches.
void main() {
  testWidgets(
    'tw-on-v0--share-section-3',
    (tester) => shareSectionGoldenTest(
      tester,
      slug: 'tw-on-v0--share-section-3',
      brightness: Brightness.light,
    ),
  );
}
