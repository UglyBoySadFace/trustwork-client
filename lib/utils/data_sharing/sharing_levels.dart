import 'package:fluffychat/utils/data_sharing/shareable_field.dart';

/// ADDRESS level (Dark-5): one level is picked at a time. Country is
/// mandatory, so there is no "none". A level shares the address down to its
/// detail, so it also sends the coarser parts (a street needs its region and
/// country to mean anything).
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

/// AGE level (Dark-5): "Don't share", then adult or minor, decade, exact age.
/// Exclusive: a level shares only its own field.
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
          f: AgeLevel.forField(f) == age,
      };

  /// Highest set level per category. Flags written by [toFlags] round-trip
  /// exactly. Legacy flags (e.g. street without region, or the cumulative age
  /// flags saved before age levels became exclusive) map up to their highest
  /// set level; see [isCanonical].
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

  /// Pre-approval state of [fields] on a consent card. An age field is on
  /// when the saved age level is at least that detailed (a decade level also
  /// answers "adult or minor"); other fields follow their own flag.
  static Map<ShareableField, bool> consentDefaults(
    Iterable<ShareableField> fields,
    Map<ShareableField, bool> flags,
  ) {
    final (_, age) = fromFlags(flags);
    return {
      for (final f in fields)
        f: f.category == ShareableCategory.age
            ? AgeLevel.forField(f).index <= age.index
            : flags[f] ?? false,
    };
  }
}
