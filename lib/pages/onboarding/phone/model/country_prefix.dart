import 'package:flutter/foundation.dart';

/// A country calling code for the phone-entry prefix picker.
@immutable
class CountryPrefix {
  /// ISO 3166-1 alpha-2 code, upper case.
  final String isoCode;

  /// `+` followed by the country calling code.
  final String dialCode;

  const CountryPrefix(this.isoCode, this.dialCode);

  /// Regional-indicator flag built from [isoCode].
  String get flagEmoji => String.fromCharCodes(
    isoCode.codeUnits.map((unit) => 0x1F1E6 + unit - 0x41),
  );

  static const cz = CountryPrefix('CZ', '+420');
  static const sk = CountryPrefix('SK', '+421');

  static const CountryPrefix defaultPrefix = cz;

  /// CZ and SK first, then the other EU member states by ISO code.
  static const List<CountryPrefix> all = [
    cz,
    sk,
    CountryPrefix('AT', '+43'),
    CountryPrefix('BE', '+32'),
    CountryPrefix('BG', '+359'),
    CountryPrefix('CY', '+357'),
    CountryPrefix('DE', '+49'),
    CountryPrefix('DK', '+45'),
    CountryPrefix('EE', '+372'),
    CountryPrefix('ES', '+34'),
    CountryPrefix('FI', '+358'),
    CountryPrefix('FR', '+33'),
    CountryPrefix('GR', '+30'),
    CountryPrefix('HR', '+385'),
    CountryPrefix('HU', '+36'),
    CountryPrefix('IE', '+353'),
    CountryPrefix('IT', '+39'),
    CountryPrefix('LT', '+370'),
    CountryPrefix('LU', '+352'),
    CountryPrefix('LV', '+371'),
    CountryPrefix('MT', '+356'),
    CountryPrefix('NL', '+31'),
    CountryPrefix('PL', '+48'),
    CountryPrefix('PT', '+351'),
    CountryPrefix('RO', '+40'),
    CountryPrefix('SE', '+46'),
    CountryPrefix('SI', '+386'),
  ];

  @override
  bool operator ==(Object other) =>
      other is CountryPrefix &&
      other.isoCode == isoCode &&
      other.dialCode == dialCode;

  @override
  int get hashCode => Object.hash(isoCode, dialCode);
}
