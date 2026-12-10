import 'package:api_client/api_client.dart';

import 'package:fluffychat/l10n/l10n.dart';

/// Design grouping of [ShareableField]s (Figma `SHARE_section`). Client-only.
enum ShareableCategory {
  address,
  age;

  /// Fields of this category ordered by [ShareableField.level].
  List<ShareableField> get fields =>
      ShareableField.values.where((f) => f.category == this).toList()
        ..sort((a, b) => a.level.compareTo(b.level));
}

/// How sensitive a [ShareableField] is, shown on the call consent card
/// ("Full address • HIGH"). Client-only.
enum ShareSensitivity {
  low,
  high;

  String label(L10n l10n) => switch (this) {
    ShareSensitivity.low => l10n.sensitivityLow,
    ShareSensitivity.high => l10n.sensitivityHigh,
  };
}

/// One of the eight pieces of verified profile data that can be shared during
/// a call invite.
///
/// The wire identifier is the canonical name used by the Trustwork middleware
/// and over the matrix to-device protocol; UI labels and value formatting
/// hang off this enum so adding a ninth field is a single switch arm rather
/// than a sweep across the codebase.
enum ShareableField {
  country('country'),
  state('state'),
  street('street'),
  streetFull('street_full'),
  fullAge('full_age'),
  decadeOfAge('decade_of_age'),
  isAdult('is_adult'),
  nationalities('nationalities');

  const ShareableField(this.wireId);

  final String wireId;

  static ShareableField? fromWire(String id) {
    for (final field in values) {
      if (field.wireId == id) return field;
    }
    return null;
  }

  /// Design category, or `null` for fields without a share section
  /// (nationalities: kept for formatting, hidden from the UI).
  ShareableCategory? get category => switch (this) {
    ShareableField.country ||
    ShareableField.state ||
    ShareableField.street ||
    ShareableField.streetFull => ShareableCategory.address,
    ShareableField.isAdult ||
    ShareableField.decadeOfAge ||
    ShareableField.fullAge => ShareableCategory.age,
    ShareableField.nationalities => null,
  };

  /// 0-based order inside [category], from least to most detailed. Used for
  /// cumulative levels (a level includes everything below it).
  /// Nationalities (no category) is 0.
  int get level => switch (this) {
    ShareableField.country => 0,
    ShareableField.state => 1,
    ShareableField.street => 2,
    ShareableField.streetFull => 3,
    ShareableField.isAdult => 0,
    ShareableField.decadeOfAge => 1,
    ShareableField.fullAge => 2,
    ShareableField.nationalities => 0,
  };

  /// Shown locked on in the share section. Visual only (decision B3): the
  /// backend does not enforce it.
  bool get isMandatory => this == ShareableField.country;

  /// Sensitivity label on the call consent card. Client-only guess from the
  /// design's two examples (plan 13 OQ2): exact address/age are high, coarse
  /// location/age and nationalities are low.
  ShareSensitivity get sensitivity => switch (this) {
    ShareableField.street ||
    ShareableField.streetFull ||
    ShareableField.fullAge => ShareSensitivity.high,
    ShareableField.country ||
    ShareableField.state ||
    ShareableField.decadeOfAge ||
    ShareableField.isAdult ||
    ShareableField.nationalities => ShareSensitivity.low,
  };

  /// Label of this field as the most specific item of a consent-card row
  /// ("Full address", "Adult or minor").
  String consentLabel(L10n l10n) => switch (this) {
    ShareableField.streetFull => l10n.fullAddress,
    ShareableField.isAdult => l10n.adultOrMinor,
    ShareableField.decadeOfAge => l10n.sharingSummaryDecade,
    ShareableField.fullAge => l10n.sharingSummaryFullAge,
    _ => label(l10n),
  };

  /// Maps this field to the matching `share_*` flag on a [SharingPreferences]
  /// instance. Returns `false` if the preference is unset.
  bool readPreference(SharingPreferences prefs) => switch (this) {
    ShareableField.country => prefs.shareCountry ?? false,
    ShareableField.state => prefs.shareState ?? false,
    ShareableField.street => prefs.shareStreet ?? false,
    ShareableField.streetFull => prefs.shareStreetFull ?? false,
    ShareableField.fullAge => prefs.shareFullAge ?? false,
    ShareableField.decadeOfAge => prefs.shareDecadeOfAge ?? false,
    ShareableField.isAdult => prefs.shareIsAdult ?? false,
    ShareableField.nationalities => prefs.shareNationalities ?? false,
  };

  /// Builds a new [SharingPreferences] from a `field → enabled` map.
  static SharingPreferences buildPreferences(Map<ShareableField, bool> values) {
    return SharingPreferences(
      (b) => b
        ..shareCountry = values[ShareableField.country] ?? false
        ..shareState = values[ShareableField.state] ?? false
        ..shareStreet = values[ShareableField.street] ?? false
        ..shareStreetFull = values[ShareableField.streetFull] ?? false
        ..shareFullAge = values[ShareableField.fullAge] ?? false
        ..shareDecadeOfAge = values[ShareableField.decadeOfAge] ?? false
        ..shareIsAdult = values[ShareableField.isAdult] ?? false
        ..shareNationalities = values[ShareableField.nationalities] ?? false,
    );
  }

  /// Maps this enum to the OpenAPI-generated [SharableField] enum used by
  /// `DataSharingApproveRequest.approvedFields`.
  SharableField toApiField() => switch (this) {
    ShareableField.country => SharableField.country,
    ShareableField.state => SharableField.state,
    ShareableField.street => SharableField.street,
    ShareableField.streetFull => SharableField.streetFull,
    ShareableField.fullAge => SharableField.fullAge,
    ShareableField.decadeOfAge => SharableField.decadeOfAge,
    ShareableField.isAdult => SharableField.isAdult,
    ShareableField.nationalities => SharableField.nationalities,
  };

  String label(L10n l10n) => switch (this) {
    ShareableField.country => l10n.shareableFieldCountry,
    ShareableField.state => l10n.shareableFieldState,
    ShareableField.street => l10n.shareableFieldStreet,
    ShareableField.streetFull => l10n.shareableFieldStreetFull,
    ShareableField.fullAge => l10n.shareableFieldFullAge,
    ShareableField.decadeOfAge => l10n.shareableFieldDecadeOfAge,
    ShareableField.isAdult => l10n.shareableFieldIsAdult,
    ShareableField.nationalities => l10n.shareableFieldNationalities,
  };

  /// Whether [data] carries a value for this field.
  bool isSharedIn(SharedData data) => switch (this) {
    ShareableField.country => data.country != null,
    ShareableField.state => data.state != null,
    ShareableField.street => data.street != null,
    ShareableField.streetFull => data.streetFull != null,
    ShareableField.fullAge => data.fullAge != null,
    ShareableField.decadeOfAge => data.decadeOfAge != null,
    ShareableField.isAdult => data.isAdult != null,
    ShareableField.nationalities => data.nationalities != null,
  };

  /// [base] with every field [extra] carries laid over it. Either may be null.
  static SharedData? merge(SharedData? base, SharedData? extra) {
    if (base == null || extra == null) return extra ?? base;
    return base.rebuild(
      (b) => b
        ..country = extra.country ?? base.country
        ..state = extra.state ?? base.state
        ..street = extra.street ?? base.street
        ..streetFull = extra.streetFull ?? base.streetFull
        ..fullAge = extra.fullAge ?? base.fullAge
        ..decadeOfAge = extra.decadeOfAge ?? base.decadeOfAge
        ..isAdult = extra.isAdult ?? base.isAdult
        ..nationalities = (extra.nationalities ?? base.nationalities)
            ?.toBuilder(),
    );
  }

  /// Returns the human-readable value of this field on [data], or `null` if
  /// the caller didn't share it.
  String? formatValue(SharedData data, L10n l10n) => switch (this) {
    ShareableField.country => data.country,
    ShareableField.state => data.state,
    ShareableField.street => data.street,
    ShareableField.streetFull => data.streetFull,
    ShareableField.fullAge => data.fullAge?.toString(),
    ShareableField.decadeOfAge => data.decadeOfAge,
    ShareableField.isAdult => switch (data.isAdult) {
      null => null,
      true => l10n.shareableFieldIsAdultYes,
      false => l10n.shareableFieldIsAdultNo,
    },
    ShareableField.nationalities => data.nationalities?.join(', '),
  };
}
