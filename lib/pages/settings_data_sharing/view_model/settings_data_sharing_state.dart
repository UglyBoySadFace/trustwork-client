import 'package:fluffychat/utils/data_sharing/shareable_field.dart';
import 'package:fluffychat/utils/data_sharing/sharing_levels.dart';

class SettingsDataSharingState {
  final bool loading;
  final bool saving;
  final String? loadError;
  final String? saveError;

  /// Last loaded or saved `share_*` flags.
  final Map<ShareableField, bool> values;

  /// Draft levels, edited on screen and sent with an explicit save.
  final AddressLevel address;
  final AgeLevel age;

  /// Individual mode: the contact has their own levels rather than the
  /// global defaults.
  final bool isOverride;

  const SettingsDataSharingState({
    this.loading = true,
    this.saving = false,
    this.loadError,
    this.saveError,
    this.values = const {},
    this.address = AddressLevel.country,
    this.age = AgeLevel.none,
    this.isOverride = false,
  });

  /// The draft differs from [values], or [values] hold legacy flags that a
  /// save would normalize (see [SharingLevels.isCanonical]).
  bool get dirty {
    final (savedAddress, savedAge) = SharingLevels.fromFlags(values);
    return savedAddress != address ||
        savedAge != age ||
        !SharingLevels.isCanonical(values);
  }

  SettingsDataSharingState copyWith({
    bool? loading,
    bool? saving,
    String? loadError,
    String? saveError,
    Map<ShareableField, bool>? values,
    AddressLevel? address,
    AgeLevel? age,
    bool? isOverride,
    bool clearLoadError = false,
    bool clearSaveError = false,
  }) => SettingsDataSharingState(
    loading: loading ?? this.loading,
    saving: saving ?? this.saving,
    loadError: clearLoadError ? null : loadError ?? this.loadError,
    saveError: clearSaveError ? null : saveError ?? this.saveError,
    values: values ?? this.values,
    address: address ?? this.address,
    age: age ?? this.age,
    isOverride: isOverride ?? this.isOverride,
  );
}
