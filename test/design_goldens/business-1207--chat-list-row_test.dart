// ignore_for_file: file_names

import 'package:flutter/material.dart';

import 'chat_list_goldens.dart';

/// Business 1745:6051: a pending request sent on behalf of a company leads
/// the chat list with the company's square logo, its name and the teal
/// "Business account – person" line.
///
/// Expected differences from the design PNG: WhatsApp-sized rows (Debugging
/// 02); no logo uploaded, so the building placeholder instead of "ABC.
/// COMPANY"; the rest of the list as in Dark-1.
void main() {
  chatListGoldenTest(
    slug: 'business-1207--chat-list-row',
    brightness: Brightness.dark,
    businessRequest: true,
  );
}
