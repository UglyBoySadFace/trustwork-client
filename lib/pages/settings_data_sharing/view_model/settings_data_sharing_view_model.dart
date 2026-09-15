import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/pages/settings_data_sharing/view_model/settings_data_sharing_state.dart';
import 'package:fluffychat/utils/data_sharing/shareable_field.dart';
import 'package:fluffychat/utils/data_sharing/sharing_levels.dart';
import 'package:fluffychat/utils/data_sharing/sharing_preferences_cache.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';

/// Global sharing defaults (Dark-5, decision B1): cumulative ADDRESS/AGE
/// levels as a draft over `GET /me/sharing-preferences`, sent with one
/// `PUT /me/sharing-preferences` on [save].
class SettingsDataSharingViewModel
    extends ValueNotifier<SettingsDataSharingState> {
  SettingsDataSharingViewModel(this._store)
    : super(const SettingsDataSharingState()) {
    _bootstrap();
  }

  final SharedPreferences _store;
  bool _disposed = false;

  /// The user changed a level since the last load/save, so a background
  /// refresh must not overwrite the draft.
  bool _touched = false;

  Future<void> _bootstrap() async {
    final cached = SharingPreferencesCache.read(_store);
    if (cached != null) _applyLoaded(cached);
    await _refresh(initial: cached == null);
  }

  Future<void> retry() => _refresh(initial: true);

  void _applyLoaded(Map<ShareableField, bool> flags) {
    final (address, age) = SharingLevels.fromFlags(flags);
    value = value.copyWith(
      loading: false,
      values: flags,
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

  /// Row switch in the ADDRESS section: on selects that level (and everything
  /// above), off drops to the level above it. Country is locked on.
  void toggleAddress(ShareableField field, bool on) {
    final level = AddressLevel.forField(field);
    if (level == AddressLevel.country) return;
    setAddressLevel(on ? level : AddressLevel.values[level.index - 1]);
  }

  /// Row switch in the AGE section; `null` is the "Don't share" row. Turning
  /// "Don't share" off selects the least detailed level.
  void toggleAge(ShareableField? field, bool on) {
    if (field == null) {
      setAgeLevel(on ? AgeLevel.none : AgeLevel.isAdult);
      return;
    }
    final level = AgeLevel.forField(field);
    setAgeLevel(on ? level : AgeLevel.values[level.index - 1]);
  }

  void clearSaveError() {
    if (value.saveError == null) return;
    value = value.copyWith(clearSaveError: true);
  }

  Future<void> _refresh({required bool initial}) async {
    try {
      final next = await SharingPreferencesCache.refresh(_store);
      if (_disposed) return;
      _applyLoaded(next);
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

  /// Sends one `PUT /me/sharing-preferences`. On failure the draft stays and
  /// [SettingsDataSharingState.saveError] is set.
  Future<void> save() async {
    if (_disposed || value.saving) return;
    final snapshot = payload;
    final address = value.address;
    final age = value.age;
    value = value.copyWith(saving: true, clearSaveError: true);
    try {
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
      // Keep edits made while the request was in flight.
      final editedMeanwhile = value.address != address || value.age != age;
      _touched = editedMeanwhile;
      final (savedAddress, savedAge) = SharingLevels.fromFlags(next);
      value = value.copyWith(
        saving: false,
        values: next,
        address: editedMeanwhile ? null : savedAddress,
        age: editedMeanwhile ? null : savedAge,
      );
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

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
