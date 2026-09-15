// ignore_for_file: file_names

import 'package:flutter/material.dart';

import 'bottom_nav_goldens.dart';

/// `Testing_Light`: light `BottomNavNew` over the app background.
///
/// Expected differences from the design PNG: only the Chats tab is On (the
/// frame shows all three On), and the icons are hand-authored SVGs.
void main() {
  bottomNavGoldenTest(
    slug: 'assets-components--testing-light',
    brightness: Brightness.light,
  );
}
