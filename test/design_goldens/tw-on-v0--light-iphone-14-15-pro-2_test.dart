// ignore_for_file: file_names

import 'package:flutter/material.dart';

import 'chat_list_goldens.dart';

/// Light-2: Chats tab with search open and a pinned pending request.
///
/// Expected differences from the design PNG: the Chats tab is On (the frame
/// shows Calls On); the chat-list filter chips are kept under the header;
/// real sample names instead of the "Ten Velkej Vopičák" placeholder; no
/// status bar; initials instead of photos; dates are a fixed past date;
/// icons are hand-authored SVGs.
void main() {
  chatListGoldenTest(
    slug: 'tw-on-v0--light-iphone-14-15-pro-2',
    brightness: Brightness.light,
  );
}
