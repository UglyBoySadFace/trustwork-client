// ignore_for_file: file_names

import 'package:flutter/material.dart';

import 'chat_list_goldens.dart';

/// Dark-1: Chats tab with search open and a pinned pending request.
///
/// Expected differences from the design PNG: the Chats tab is On (the frame
/// shows Calls On); the chat-list filter chips are kept under the header; no
/// status bar; initials instead of photos/astronauts for contacts; dates are
/// a fixed past date; icons are hand-authored SVGs.
void main() {
  chatListGoldenTest(
    slug: 'tw-on-v0--dark-iphone-14-15-pro-1',
    brightness: Brightness.dark,
  );
}
