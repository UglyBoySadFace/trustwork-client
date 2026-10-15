import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/pages/settings_data_sharing/view_model/settings_data_sharing_state.dart';
import 'package:fluffychat/utils/data_sharing/individual_sharing_store.dart';
import 'package:fluffychat/utils/data_sharing/shareable_field.dart';
import 'package:fluffychat/utils/data_sharing/sharing_levels.dart';
import 'package:fluffychat/utils/data_sharing/sharing_preferences_cache.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';

/// Global sharing defaults (Dark-5, decision B1): one ADDRESS and one AGE
/// level as a draft over `GET /me/sharing-preferences`, sent with one
/// `PUT /me/sharing-preferences` on [save].
///
/// With a [contactId] it edits that contact's individual levels instead
/// (`/me/sharing-preferences/contacts/{id}` via [IndividualSharingStore]),
/// starting from the global defaults until the first save.
class SettingsDataSharingViewModel
    extends ValueNotifier<SettingsDataSharingState> {
  SettingsDataSharingViewModel(this._store, {this.contactId})
    : super(const SettingsDataSharingState()) {
    _bootstrap();
  }

  final SharedPreferences _store;

  /// Matrix ID of the contact whose individual levels are edited, or null
  /// for the global defaults.
  final String? contactId;
  bool _disposed = false;

  /// The user changed a level since the last load/save, so a background
  /// refresh must not overwrite the draft.
  bool _touched = false;

  Future<void> _bootstrap() async {
    final contactId = this.contactId;
    final cached = contactId == null
        ? SharingPreferencesCache.read(_store)
        : IndividualSharingStore.effective(_store, contactId);
    if (cached != null) {
      _applyLoaded(
        cached,
        isOverride:
            contactId != null &&
            IndividualSharingStore.read(_store, contactId) != null,
      );
    }
    await _refresh(initial: cached == null);
  }

  Future<void> retry() => _refresh(initial: true);

  void _applyLoaded(
    Map<ShareableField, bool> flags, {
    bool isOverride = false,
  }) {
    final (address, age) = SharingLevels.fromFlags(flags);
    value = value.copyWith(
      loading: false,
      values: flags,
      isOverride: isOverride,
      address: _touched ? null : address,
      age: _touched ? null : age,
      clearLoadError: true,
    );
  }

  void setAddressLevel(AddressLevel level) {
    if (level == value.address) return;
    _touched = true;
    value = value.copyWith(address: level, clearSaveError: true);
  }

  void setAgeLevel(AgeLevel level) {
    if (level == value.age) return;
    _touched = true;
    value = value.copyWith(age: level, clearSaveError: true);
  }

  /// Row switch in the ADDRESS section: on selects that level, off drops
  /// back to country only. Country is locked on.
  void toggleAddress(ShareableField field, bool on) {
    final level = AddressLevel.forField(field);
    if (level == AddressLevel.country) return;
    setAddressLevel(on ? level : AddressLevel.country);
  }

  /// Row switch in the AGE section; `null` is the "Don't share" row. On
  /// selects that level, off drops to "Don't share". Turning "Don't share"
  /// off selects the least detailed level.
  void toggleAge(ShareableField? field, bool on) {
    if (field == null) {
      setAgeLevel(on ? AgeLevel.none : AgeLevel.isAdult);
      return;
    }
    setAgeLevel(on ? AgeLevel.forField(field) : AgeLevel.none);
  }

  void clearSaveError() {
    if (value.saveError == null) return;
    value = value.copyWith(clearSaveError: true);
  }

  Future<void> _refresh({required bool initial}) async {
    try {
      final contactId = this.contactId;
      final (next, isOverride) = contactId == null
          ? (await SharingPreferencesCache.refresh(_store), false)
          : await IndividualSharingStore.refresh(_store, contactId);
      if (_disposed) return;
      _applyLoaded(next, isOverride: isOverride);
    } on DioException catch (e) {
      if (_disposed) return;
      if (initial) {
        value = value.copyWith(
          loading: false,
          loadError: TrustworkApiService.friendlyError(e),
        );
      }
    } catch (_) {
      if (_disposed) return;
      if (initial) {
        value = value.copyWith(
          loading: false,
          loadError: 'Couldn\'t load preferences. Please try again.',
        );
      }
    }
  }

  /// Payload for [save]: the draft levels over the last saved flags, so
  /// fields without a section (nationalities) are sent unchanged.
  @visibleForTesting
  Map<ShareableField, bool> get payload => {
    for (final f in ShareableField.values) f: value.values[f] ?? false,
    ...SharingLevels.toFlags(value.address, value.age),
  };

  /// Sends one `PUT /me/sharing-preferences` (or the contact's override).
  /// On failure the draft stays and [SettingsDataSharingState.saveError] is
  /// set.
  Future<void> save() async {
    if (_disposed || value.saving) return;
    final snapshot = payload;
    final address = value.address;
    final age = value.age;
    value = value.copyWith(saving: true, clearSaveError: true);
    final contactId = this.contactId;
    try {
      if (contactId != null) {
        final next = await IndividualSharingStore.save(
          _store,
          contactId,
          snapshot,
        );
        if (_disposed) return;
        _applySaved(next, address, age);
        value = value.copyWith(isOverride: true);
        return;
      }
      final response = await TrustworkApiService.instance.authedRequest(
        (token) => TrustworkApiService.instance.sharing
            .updateSharingPreferencesMeSharingPreferencesPut(
              sharingPreferences: ShareableField.buildPreferences(snapshot),
              headers: <String, String>{'Authorization': 'Bearer $token'},
            ),
      );
      final updated = response.data;
      final next = updated != null
          ? SharingPreferencesCache.toMap(updated)
          : snapshot;
      await SharingPreferencesCache.write(_store, next);
      if (_disposed) return;
      _applySaved(next, address, age);
    } on DioException catch (e) {
      if (_disposed) return;
      value = value.copyWith(
        saving: false,
        saveError: TrustworkApiService.friendlyError(e),
      );
    } catch (_) {
      if (_disposed) return;
      value = value.copyWith(
        saving: false,
        saveError: 'Couldn\'t save changes. Please try again.',
      );
    }
  }

  /// Individual mode: drops the contact's own levels so they get the global
  /// defaults again. Errors land in [SettingsDataSharingState.saveError].
  Future<void> resetToGeneral() async {
    final contactId = this.contactId;
    if (_disposed || contactId == null || value.saving) return;
    value = value.copyWith(saving: true, clearSaveError: true);
    try {
      await IndividualSharingStore.reset(_store, contactId);
      final defaults =
          SharingPreferencesCache.read(_store) ??
          await SharingPreferencesCache.refresh(_store);
      if (_disposed) return;
      _touched = false;
      _applyLoaded(defaults);
      value = value.copyWith(saving: false);
    } on DioException catch (e) {
      if (_disposed) return;
      value = value.copyWith(
        saving: false,
        saveError: TrustworkApiService.friendlyError(e),
      );
    } catch (_) {
      if (_disposed) return;
      value = value.copyWith(
        saving: false,
        saveError: 'Couldn\'t reset. Please try again.',
      );
    }
  }

  void _applySaved(
    Map<ShareableField, bool> next,
    AddressLevel address,
    AgeLevel age,
  ) {
    // Keep edits made while the save was in flight.
    final editedMeanwhile = value.address != address || value.age != age;
    _touched = editedMeanwhile;
    final (savedAddress, savedAge) = SharingLevels.fromFlags(next);
    value = value.copyWith(
      saving: false,
      values: next,
      address: editedMeanwhile ? null : savedAddress,
      age: editedMeanwhile ? null : savedAge,
    );
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
