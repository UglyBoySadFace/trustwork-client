import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/utils/data_sharing/shareable_field.dart';
import 'package:fluffychat/utils/data_sharing/sharing_preferences_cache.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';

/// Per-contact `share_*` overrides (`/me/sharing-preferences/contacts/{id}`),
/// keyed by the contact's Matrix ID, with a local copy so the consent
/// prompts can pre-tick without an API round-trip.
///
/// A contact without an override uses the global defaults
/// ([SharingPreferencesCache]); [effective] resolves that.
class IndividualSharingStore {
  static const String _keyPrefix = 'tw_individual_sharing.';

  /// The cached override for [contactId], or null when it has none.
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

  static Future<void> remove(SharedPreferences store, String contactId) =>
      store.remove('$_keyPrefix$contactId');

  /// What [contactId] gets: their cached override, else the cached global
  /// defaults.
  static Map<ShareableField, bool>? effective(
    SharedPreferences store,
    String contactId,
  ) => read(store, contactId) ?? SharingPreferencesCache.read(store);

  /// Fetches what applies to [contactId] (their override or the global
  /// defaults), updates the cached override and returns the flags plus
  /// whether they are an override.
  static Future<(Map<ShareableField, bool>, bool)> refresh(
    SharedPreferences store,
    String contactId,
  ) async {
    final response = await TrustworkApiService.instance.authedRequest(
      (token) => TrustworkApiService.instance.sharing
          .getContactSharingPreferencesMeSharingPreferencesContactsMatrixUserIdGet(
            matrixUserId: contactId,
            headers: <String, String>{'Authorization': 'Bearer $token'},
          ),
    );
    final data = response.data;
    if (data == null) {
      throw StateError('Empty contact sharing preferences response');
    }
    final map = SharingPreferencesCache.toMap(data.preferences);
    if (data.isOverride) {
      await write(store, contactId, map);
    } else {
      await remove(store, contactId);
    }
    return (map, data.isOverride);
  }

  /// Saves [values] as [contactId]'s override and returns what the server
  /// stored.
  static Future<Map<ShareableField, bool>> save(
    SharedPreferences store,
    String contactId,
    Map<ShareableField, bool> values,
  ) async {
    final response = await TrustworkApiService.instance.authedRequest(
      (token) => TrustworkApiService.instance.sharing
          .updateContactSharingPreferencesMeSharingPreferencesContactsMatrixUserIdPut(
            matrixUserId: contactId,
            sharingPreferences: ShareableField.buildPreferences(values),
            headers: <String, String>{'Authorization': 'Bearer $token'},
          ),
    );
    final data = response.data;
    final map = data != null
        ? SharingPreferencesCache.toMap(data.preferences)
        : values;
    await write(store, contactId, map);
    return map;
  }

  /// Drops [contactId]'s override so they get the global defaults again.
  static Future<void> reset(SharedPreferences store, String contactId) async {
    await TrustworkApiService.instance.authedRequest(
      (token) => TrustworkApiService.instance.sharing
          .deleteContactSharingPreferencesMeSharingPreferencesContactsMatrixUserIdDelete(
            matrixUserId: contactId,
            headers: <String, String>{'Authorization': 'Bearer $token'},
          ),
    );
    await remove(store, contactId);
  }
}
