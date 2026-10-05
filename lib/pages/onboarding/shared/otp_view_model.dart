import 'dart:async';

import 'package:flutter/material.dart';

import 'package:dio/dio.dart';

import 'package:fluffychat/utils/trustwork_api_service.dart';

class OtpState {
  final String code;
  final int resendCooldown;
  final bool isLoading;
  final String? error;

  const OtpState({
    this.code = '',
    this.resendCooldown = 30,
    this.isLoading = false,
    this.error,
  });

  OtpState copyWith({
    String? code,
    int? resendCooldown,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) => OtpState(
    code: code ?? this.code,
    resendCooldown: resendCooldown ?? this.resendCooldown,
    isLoading: isLoading ?? this.isLoading,
    error: clearError ? null : error ?? this.error,
  );
}

abstract class OtpViewModel extends ValueNotifier<OtpState> {
  Timer? _timer;

  OtpViewModel() : super(const OtpState()) {
    _startCooldown();
  }

  void _startCooldown() {
    _timer?.cancel();
    value = value.copyWith(resendCooldown: 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (value.resendCooldown <= 1) {
        timer.cancel();
        value = value.copyWith(resendCooldown: 0);
      } else {
        value = value.copyWith(resendCooldown: value.resendCooldown - 1);
      }
    });
  }

  void onCodeChanged(String code) {
    value = value.copyWith(code: code, clearError: true);
  }

  /// Asks the server for a new code. The phone step has no SMS backend yet,
  /// so by default nothing is sent.
  Future<void> resendCode() async {}

  Future<void> onResend() async {
    if (value.resendCooldown > 0 || value.isLoading) return;
    value = value.copyWith(isLoading: true, clearError: true);
    try {
      await resendCode();
      value = value.copyWith(isLoading: false);
      _startCooldown();
    } on DioException catch (e) {
      value = value.copyWith(
        isLoading: false,
        error: TrustworkApiService.friendlyError(e),
      );
    } catch (_) {
      value = value.copyWith(
        isLoading: false,
        error: 'Failed to send code. Please try again.',
      );
    }
  }

  Future<void> onVerify(BuildContext context, String code);

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
