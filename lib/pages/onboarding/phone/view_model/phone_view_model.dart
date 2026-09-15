import 'package:flutter/material.dart';

import 'package:dio/dio.dart';
import 'package:go_router/go_router.dart';

import 'package:fluffychat/pages/onboarding/onboarding_flow_coordinator.dart';
import 'package:fluffychat/pages/onboarding/phone/model/country_prefix.dart';
import 'package:fluffychat/pages/onboarding/phone/view_model/phone_state.dart';
import 'package:fluffychat/pages/onboarding/shared/grouped_digits_formatter.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';

class PhoneViewModel extends ValueNotifier<PhoneState> {
  /// National number, displayed grouped in threes ("776 836 170").
  final phoneController = TextEditingController();

  PhoneViewModel() : super(const PhoneState()) {
    phoneController.addListener(_onPhoneChanged);
  }

  /// Longest national number the field accepts (E.164 allows 15 digits
  /// including the country code).
  static const int maxNationalDigits = 14;

  static final _e164 = RegExp(r'^\+[1-9]\d{6,14}$');

  /// Composes `prefix.dialCode + digits(nationalNumber)`. Returns null when
  /// the result is not a plausible E.164 number (+ followed by 7–15 digits,
  /// the same rule the old free-text parser used).
  static String? composeE164(CountryPrefix prefix, String nationalNumber) {
    final digits = GroupedDigitsFormatter.digitsOnly(nationalNumber);
    if (digits.isEmpty) return null;
    final e164 = '${prefix.dialCode}$digits';
    return _e164.hasMatch(e164) ? e164 : null;
  }

  String? get e164 => composeE164(value.prefix, phoneController.text);

  void _onPhoneChanged() {
    value = value.copyWith(isValid: e164 != null, clearError: true);
  }

  void onPrefixChanged(CountryPrefix prefix) {
    value = value.copyWith(prefix: prefix, clearError: true);
    value = value.copyWith(isValid: e164 != null);
  }

  Future<void> onContinue(BuildContext context) async {
    final e164 = this.e164;
    if (e164 == null) {
      value = value.copyWith(error: 'Enter a valid phone number.');
      return;
    }
    value = value.copyWith(isLoading: true, clearError: true);
    final phone = e164;
    try {
      final response = await TrustworkApiService.instance.phoneAuth
          .phoneCheckAuthPhoneCheckGet(phone: phone);
      final isRegistered = response.data?.registered ?? false;
      OnboardingFlowCoordinator.instance
        ..phoneNumber = phone
        ..isRegistered = isRegistered;
      value = value.copyWith(isLoading: false);
      if (context.mounted) {
        context.push(
          isRegistered ? '/onboarding/account-exists' : '/onboarding/email-new',
        );
      }
    } on DioException catch (e) {
      value = value.copyWith(
        isLoading: false,
        error: TrustworkApiService.friendlyError(e),
      );
    } catch (_) {
      value = value.copyWith(
        isLoading: false,
        error: 'Something went wrong. Please try again.',
      );
    }
  }

  @override
  void dispose() {
    phoneController.removeListener(_onPhoneChanged);
    phoneController.dispose();
    super.dispose();
  }
}
