import 'package:fluffychat/pages/onboarding/phone/model/country_prefix.dart';

class PhoneState {
  final CountryPrefix prefix;
  final bool isValid;
  final bool isLoading;
  final String? error;

  const PhoneState({
    this.prefix = CountryPrefix.defaultPrefix,
    this.isValid = false,
    this.isLoading = false,
    this.error,
  });

  PhoneState copyWith({
    CountryPrefix? prefix,
    bool? isValid,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) => PhoneState(
    prefix: prefix ?? this.prefix,
    isValid: isValid ?? this.isValid,
    isLoading: isLoading ?? this.isLoading,
    error: clearError ? null : error ?? this.error,
  );
}
