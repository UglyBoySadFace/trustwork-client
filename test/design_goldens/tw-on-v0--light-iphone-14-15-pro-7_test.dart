// ignore_for_file: file_names

import 'package:flutter/material.dart';

import 'sharing_defaults_goldens.dart';

/// Light-7 is an older, partial iteration of Dark-5 (brand bar, "Done", empty
/// AGE group, no summaries). This golden renders the Dark-5 layout in the
/// light theme at the Dark-5 frame size (393x1067, not Light-7's 393x852);
/// only the light colours come from Light-7. Same expected differences as
/// the Dark-5 golden.
void main() {
  sharingDefaultsGoldenTest(
    'tw-on-v0--light-iphone-14-15-pro-7',
    Brightness.light,
  );
}
