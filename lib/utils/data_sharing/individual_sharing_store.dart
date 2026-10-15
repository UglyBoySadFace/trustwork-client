import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/utils/data_sharing/shareable_field.dart';

/// Per-contact `share_*` overrides, keyed by the contact's Matrix ID.
///
/// Device-local only: the middleware has no per-contact sharing endpoint
/// yet, so these don't change what a contact can fetch. Move them to the API
/// once it exists.
class IndividualSharingStore {
  static const String _keyPrefix = 'tw_individual_sharing.';

  static Map<ShareableField, bool>? read(
    SharedPreferences store,
    String contactId,
  ) {
    final raw = store.getString('$_keyPrefix$contactId');
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return {
        for (final f in ShareableField.values) f: decoded[f.wireId] == true,
      };
    } catch (_) {
      return null;
    }
  }

  static Future<void> write(
    SharedPreferences store,
    String contactId,
    Map<ShareableField, bool> values,
  ) => store.setString(
    '$_keyPrefix$contactId',
    jsonEncode({
      for (final entry in values.entries) entry.key.wireId: entry.value,
    }),
  );
}
