import 'dart:convert';

import 'package:api_client/api_client.dart';

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';

class OnboardingFlowCoordinator {
  static final instance = OnboardingFlowCoordinator._();
  OnboardingFlowCoordinator._();

  static const emailNewVerifyRoute = '/onboarding/email-new/verify';
  static const emailReactivateVerifyRoute =
      '/onboarding/email-reactivate/verify';

  /// Email-code steps the flow can be resumed on after the process is killed
  /// (e.g. Android reclaiming the app while the user reads the code in their
  /// mail app). Anything else found in storage is ignored.
  static const resumableRoutes = {
    emailNewVerifyRoute,
    emailReactivateVerifyRoute,
  };

  /// How long after sending a code the verify step is still restored. Past
  /// this the code has almost certainly expired, so the user starts over.
  static const resumeMaxAge = Duration(minutes: 30);

  static const _resumeKey = 'trustwork.onboarding_resume';

  String? phoneNumber;
  bool? isRegistered;
  String? newEmail;
  AuthResponse? authResponse;
  String? matrixLoginToken;
  String? matrixDeviceId;

  /// Persists what is needed to land back on the code-entry step. Call right
  /// after the server accepted the "send code" request. Never stores the code
  /// or any token.
  Future<void> saveCodeSent({required String route, DateTime? now}) {
    assert(resumableRoutes.contains(route));
    return AppSettings.store.setString(
      _resumeKey,
      jsonEncode(<String, Object?>{
        'route': route,
        'phone': phoneNumber,
        'isRegistered': isRegistered,
        'email': newEmail,
        'sentAt': (now ?? DateTime.now()).millisecondsSinceEpoch,
      }),
    );
  }

  /// If a code was sent and the app was killed before it was entered,
  /// repopulates the in-memory state and returns the route of the verify step.
  /// Returns null (and drops anything unusable) otherwise. Does not contact
  /// the server, so no code is re-sent.
  String? restore({DateTime? now}) {
    final raw = AppSettings.store.getString(_resumeKey);
    if (raw == null) return null;
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final route = data['route'] as String?;
      final email = data['email'] as String?;
      final sentAt = DateTime.fromMillisecondsSinceEpoch(
        data['sentAt'] as int,
      );
      final age = (now ?? DateTime.now()).difference(sentAt);
      if (route != null &&
          resumableRoutes.contains(route) &&
          email != null &&
          email.isNotEmpty &&
          !age.isNegative &&
          age <= resumeMaxAge) {
        phoneNumber = data['phone'] as String?;
        isRegistered = data['isRegistered'] as bool?;
        newEmail = email;
        return route;
      }
    } catch (_) {
      // Fall through and drop the unusable entry.
    }
    clearResume();
    return null;
  }

  /// Sends a new code to [newEmail] for the verify step at [route], and
  /// restarts its resume window.
  Future<void> resendEmailCode({required String route}) async {
    await TrustworkApiService.instance.emailAuth.emailStartAuthEmailStartPost(
      emailStartRequest: EmailStartRequest((b) => b..email = newEmail ?? ''),
    );
    await saveCodeSent(route: route);
  }

  Future<void> clearResume() => AppSettings.store.remove(_resumeKey);

  void reset() {
    phoneNumber = null;
    isRegistered = null;
    newEmail = null;
    authResponse = null;
    matrixLoginToken = null;
    matrixDeviceId = null;
    clearResume();
  }
}
