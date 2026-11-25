import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/utils/trustwork_api_service.dart';

/// The company an accepted contact represents — set when they reached the user
/// on behalf of a business account (`ContactSummary.business`).
@immutable
class ContactBusiness {
  final int id;
  final String name;
  final String? description;

  /// `mxc://` URI of the logo, if any.
  final String? logoUrl;

  const ContactBusiness({
    required this.id,
    required this.name,
    this.description,
    this.logoUrl,
  });

  Uri? get logoUri => logoUrl == null ? null : Uri.tryParse(logoUrl!);

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'logo_url': logoUrl,
  };

  static ContactBusiness? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final name = json['name'];
    if (id is! int || name is! String) return null;
    return ContactBusiness(
      id: id,
      name: name,
      description: json['description'] as String?,
      logoUrl: json['logo_url'] as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ContactBusiness &&
      other.id == id &&
      other.name == name &&
      other.description == description &&
      other.logoUrl == logoUrl;

  @override
  int get hashCode => Object.hash(id, name, description, logoUrl);
}

/// Synchronous, persisted cache mapping `matrix_user_id -> display_name` for
/// accepted contacts, sourced from `GET /contacts`. Strangers only ever
/// resolve to their opaque Matrix ID via [label] until a contact request is
/// accepted and this cache is refreshed.
class ContactsCache {
  static const String storageKey = 'tw_contacts_cache';

  /// Business contacts are stored beside the names, so an older cache (names
  /// only) still loads.
  static const String businessStorageKey = 'tw_contacts_business_cache';

  Map<String, String> _displayNames = {};
  Map<String, ContactBusiness> _businesses = {};

  /// The company [matrixUserId] represents, or null for a personal contact
  /// (and for anyone who isn't an accepted contact).
  ContactBusiness? business(String matrixUserId) => _businesses[matrixUserId];

  /// Bumped whenever the cached contacts are replaced ([loadFromStore],
  /// [refresh]), so open views can re-evaluate contact-dependent state, e.g.
  /// the composer gate `canSendInRoom` after a contact request is accepted.
  final ValueNotifier<int> revision = ValueNotifier(0);

  String? displayName(String matrixUserId) => _displayNames[matrixUserId];

  bool isContact(String matrixUserId) =>
      _displayNames.containsKey(matrixUserId);

  /// Returns the cached display name for [matrixUserId], falling back to the
  /// Matrix ID itself when no accepted contact is known.
  String label(String matrixUserId) =>
      displayName(matrixUserId) ?? matrixUserId;

  /// All accepted contacts as `matrix_user_id -> display_name` entries.
  Iterable<MapEntry<String, String>> get entries => _displayNames.entries;

  void loadFromStore(SharedPreferences store) {
    final raw = store.getString(storageKey);
    if (raw == null) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      _displayNames = decoded.map(
        (key, value) => MapEntry(key as String, value as String),
      );
      _businesses = _decodeBusinesses(store.getString(businessStorageKey));
      revision.value++;
    } catch (_) {
      // Ignore corrupt cache entries; refresh() will repopulate it.
    }
  }

  Future<void> refresh(SharedPreferences store) async {
    final contacts = await TrustworkApiService.instance.getContacts();
    _displayNames = {
      for (final c in contacts)
        if (c.matrixUserId != null) c.matrixUserId!: c.displayName,
    };
    _businesses = {
      for (final c in contacts)
        if (c.matrixUserId != null && c.business != null)
          c.matrixUserId!: ContactBusiness(
            id: c.business!.id,
            name: c.business!.name,
            description: c.business!.description,
            logoUrl: c.business!.logoUrl,
          ),
    };
    revision.value++;
    await store.setString(storageKey, jsonEncode(_displayNames));
    await store.setString(
      businessStorageKey,
      jsonEncode(
        _businesses.map((key, value) => MapEntry(key, value.toJson())),
      ),
    );
  }

  static Map<String, ContactBusiness> _decodeBusinesses(String? raw) {
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      return {
        for (final entry in decoded.entries)
          entry.key as String: ?ContactBusiness.fromJson(entry.value),
      };
    } catch (_) {
      return {};
    }
  }
}
