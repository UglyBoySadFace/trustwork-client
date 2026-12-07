// ignore_for_file: file_names

import 'package:flutter/material.dart';

import 'package:api_client/api_client.dart';

import 'chat_list_goldens.dart';

/// Extra IDs 1739:4774: a pending request that came through one of my Extra
/// IDs says so under the name — "Via Extra ID: <label>" in blue with an
/// image icon — above the request's message.
///
/// Expected differences from the design PNG: WhatsApp-sized rows (Debugging
/// 02); Material's add-photo icon for lucide:image-plus; the rest of the
/// list as in Dark-1.
void main() {
  chatListGoldenTest(
    slug: 'extra-ids--chat-list-row',
    brightness: Brightness.dark,
    extraId: ExtraIdStamp(
      (b) => b
        ..number = 1
        ..extraId = '42077683617001'
        ..label = '[Extra ID label]',
    ),
  );
}
