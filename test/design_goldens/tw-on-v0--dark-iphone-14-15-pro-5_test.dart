// ignore_for_file: file_names

import 'package:flutter/material.dart';

import 'sharing_defaults_goldens.dart';

/// Dark-5: global sharing defaults (decision B1), address level = country,
/// age level = none.
///
/// Expected differences from the design PNG:
/// - no contact header (avatar, name, Trustwork ID, country): B1 makes this
///   the global defaults screen, so the sections start right under the bar;
/// - "What you share with them" / "They see: …" instead of "TEN";
/// - switches show the server-default state (country only, age "Don't
///   share"), while the PNG mixes levels inconsistently;
/// - the explanation reads "Choose one level per category": levels are
///   exclusive (2026-09-29), not "higher levels include everything above";
/// - row labels reuse the existing field strings ("Region / state", "Full
///   address", "Adult", "Decade of age", "Age"), no own values under the rows
///   except the country placeholder (B3); the flag emoji renders as a box;
/// - the info note reads as global defaults (no "only to TEN");
/// - Save changes is disabled (grey) until a level changes;
/// - no status bar; hand-authored icons.
void main() {
  sharingDefaultsGoldenTest(
    'tw-on-v0--dark-iphone-14-15-pro-5',
    Brightness.dark,
  );
}
