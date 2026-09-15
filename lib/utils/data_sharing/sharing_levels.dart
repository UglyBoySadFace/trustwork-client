import 'package:fluffychat/utils/data_sharing/shareable_field.dart';

/// Cumulative ADDRESS level (Dark-5): each level includes everything above
/// it. Country is mandatory, so there is no "none".
enum AddressLevel {
  country(ShareableField.country),
  region(ShareableField.state),
  street(ShareableField.street),
  streetFull(ShareableField.streetFull);

  const AddressLevel(this.field);

  /// The row that turns this level on.
  final ShareableField field;

  static AddressLevel forField(ShareableField field) =>
      values.firstWhere((l) => l.field == field);
}

/// Cumulative AGE level (Dark-5): "Don't share", then adult or minor, decade,
/// exact age. Each level includes everything above it.
enum AgeLevel {
  none(null),
  isAdult(ShareableField.isAdult),
  decadeOfAge(ShareableField.decadeOfAge),
  fullAge(ShareableField.fullAge);

  const AgeLevel(this.field);

  /// The row that turns this level on; `null` for [none].
  final ShareableField? field;

  static AgeLevel forField(ShareableField field) =>
      values.firstWhere((l) => l.field == field);
}

/// Client-side level model over the existing `share_*` booleans of
/// `GET/PUT /me/sharing-preferences`.
abstract final class SharingLevels {
  /// Flags for the address and age fields. Country is always `true` (it is
  /// mandatory); nationalities is not included, so callers merge it from the
  /// last saved map.
  static Map<ShareableField, bool> toFlags(AddressLevel address, AgeLevel age) =>
      {
        for (final f in ShareableCategory.address.fields)
          f: AddressLevel.forField(f).index <= address.index,
        for (final f in ShareableCategory.age.fields)
          f: AgeLevel.forField(f).index <= age.index,
      };

  /// Highest set level per category. Contiguous flags round-trip exactly.
  /// Legacy non-contiguous flags (e.g. street without region) map up to
  /// their highest set level; see [isCanonical].
  static (AddressLevel, AgeLevel) fromFlags(Map<ShareableField, bool> flags) {
    var address = AddressLevel.country;
    for (final level in AddressLevel.values) {
      if (flags[level.field] == true) address = level;
    }
    var age = AgeLevel.none;
    for (final level in AgeLevel.values.skip(1)) {
      if (flags[level.field] == true) age = level;
    }
    return (address, age);
  }

  /// Whether [flags] already equal what [fromFlags] + [toFlags] would save.
  /// A missing/false country alone does not count: it is sent as `true` with
  /// the next save anyway, and flagging it would enable Save for everyone on
  /// the server defaults.
  static bool isCanonical(Map<ShareableField, bool> flags) {
    final (address, age) = fromFlags(flags);
    final normalized = toFlags(address, age);
    return normalized.entries.every(
      (e) => e.key == ShareableField.country || (flags[e.key] ?? false) == e.value,
    );
  }
}
