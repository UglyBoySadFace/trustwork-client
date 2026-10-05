import 'package:flutter/material.dart';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/pages/onboarding/email_new/view_model/email_new_view_model.dart';
import 'package:fluffychat/pages/onboarding/email_new_verify/view_model/email_new_verify_view_model.dart';
import 'package:fluffychat/pages/onboarding/email_reactivate/view_model/email_reactivate_verify_view_model.dart';
import 'package:fluffychat/pages/onboarding/email_reactivate/view_model/email_reactivate_view_model.dart';
import 'package:fluffychat/pages/onboarding/onboarding_flow_coordinator.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import '../../utils/trustwork_test_helpers.dart';

/// Simulates a fresh process: the in-memory state is gone, only
/// SharedPreferences survives.
void _forgetInMemoryState() {
  OnboardingFlowCoordinator.instance
    ..phoneNumber = null
    ..isRegistered = null
    ..newEmail = null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final coordinator = OnboardingFlowCoordinator.instance;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await AppSettings.init(loadWebConfigFile: false);
    await AppSettings.store.clear();
    _forgetInMemoryState();
    mockSecureStorage();
  });

  group('OnboardingFlowCoordinator resume', () {
    test('restores the verify step and its data on a fresh start', () async {
      coordinator
        ..phoneNumber = '+420123456789'
        ..isRegistered = false
        ..newEmail = 'a@b.cz';
      await coordinator.saveCodeSent(
        route: OnboardingFlowCoordinator.emailNewVerifyRoute,
      );

      _forgetInMemoryState();
      expect(coordinator.newEmail, isNull);

      expect(
        coordinator.restore(),
        OnboardingFlowCoordinator.emailNewVerifyRoute,
      );
      expect(coordinator.phoneNumber, '+420123456789');
      expect(coordinator.isRegistered, isFalse);
      expect(coordinator.newEmail, 'a@b.cz');
    });

    test('returns null when nothing was saved', () {
      expect(coordinator.restore(), isNull);
    });

    test('does not restore, and drops, a stale entry', () async {
      coordinator.newEmail = 'a@b.cz';
      final sentAt = DateTime(2026, 1, 1, 12);
      await coordinator.saveCodeSent(
        route: OnboardingFlowCoordinator.emailReactivateVerifyRoute,
        now: sentAt,
      );
      _forgetInMemoryState();

      final tooLate = sentAt.add(
        OnboardingFlowCoordinator.resumeMaxAge + const Duration(seconds: 1),
      );
      expect(coordinator.restore(now: tooLate), isNull);
      expect(coordinator.newEmail, isNull);
      // Dropped for good, not just ignored once.
      expect(coordinator.restore(now: sentAt), isNull);
    });

    test('restores right up to the age limit', () async {
      coordinator.newEmail = 'a@b.cz';
      final sentAt = DateTime(2026, 1, 1, 12);
      await coordinator.saveCodeSent(
        route: OnboardingFlowCoordinator.emailReactivateVerifyRoute,
        now: sentAt,
      );
      _forgetInMemoryState();

      expect(
        coordinator.restore(
          now: sentAt.add(OnboardingFlowCoordinator.resumeMaxAge),
        ),
        OnboardingFlowCoordinator.emailReactivateVerifyRoute,
      );
    });

    test('ignores malformed or unknown-route entries', () async {
      await AppSettings.store.setString('trustwork.onboarding_resume', '{oops');
      expect(coordinator.restore(), isNull);
      expect(
        AppSettings.store.getString('trustwork.onboarding_resume'),
        isNull,
      );

      await AppSettings.store.setString(
        'trustwork.onboarding_resume',
        '{"route":"/rooms","email":"a@b.cz",'
            '"sentAt":${DateTime.now().millisecondsSinceEpoch}}',
      );
      expect(coordinator.restore(), isNull);
    });

    test('clearResume and reset forget the saved step', () async {
      coordinator.newEmail = 'a@b.cz';
      await coordinator.saveCodeSent(
        route: OnboardingFlowCoordinator.emailNewVerifyRoute,
      );
      await coordinator.clearResume();
      expect(coordinator.restore(), isNull);

      await coordinator.saveCodeSent(
        route: OnboardingFlowCoordinator.emailNewVerifyRoute,
      );
      coordinator.reset();
      _forgetInMemoryState();
      expect(coordinator.restore(), isNull);
    });
  });

  group('view models', () {
    late List<RequestOptions> requests;

    Future<void> pumpAndRun(
      WidgetTester tester,
      Future<void> Function(BuildContext context) action,
    ) async {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: TextButton(
                onPressed: () => action(context),
                child: const Text('go'),
              ),
            ),
          ),
          for (final path in [
            '/onboarding/email-new/verify',
            '/onboarding/email-reactivate/verify',
            '/onboarding/welcome',
          ])
            GoRoute(path: path, builder: (context, state) => Text('at $path')),
        ],
      );
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
    }

    setUp(() {
      requests = [];
      TrustworkApiService.instance.dio.httpClientAdapter = MockAdapter((
        options,
      ) async {
        requests.add(options);
        if (options.path.endsWith('/auth/email/start')) {
          return jsonBody(200, <String, Object>{
            'message': 'sent',
            'expires_in': 600,
          });
        }
        return jsonBody(200, <String, Object>{
          'access_token': 'access',
          'refresh_token': 'refresh',
          'expires_in': 3600,
          'user': <String, Object>{
            'id': 1,
            'display_name': 'Test',
            'subscription_status': 'free',
          },
        });
      });
    });

    testWidgets('new-account email step saves the pending code step', (
      tester,
    ) async {
      coordinator
        ..phoneNumber = '+420123456789'
        ..isRegistered = false;
      final vm = EmailNewViewModel();
      addTearDown(vm.dispose);
      vm.emailController.text = 'new@example.com';

      await pumpAndRun(tester, vm.onContinue);
      expect(find.text('at /onboarding/email-new/verify'), findsOneWidget);

      _forgetInMemoryState();
      expect(
        coordinator.restore(),
        OnboardingFlowCoordinator.emailNewVerifyRoute,
      );
      expect(coordinator.newEmail, 'new@example.com');
      expect(coordinator.phoneNumber, '+420123456789');
      expect(coordinator.isRegistered, isFalse);
      // Restoring is local only: no second "send code" request.
      expect(
        requests.where((r) => r.path.endsWith('/auth/email/start')),
        hasLength(1),
      );
    });

    testWidgets('reactivate email step saves the pending code step', (
      tester,
    ) async {
      final vm = EmailReactivateViewModel();
      addTearDown(vm.dispose);
      vm.emailController.text = 'back@example.com';

      await pumpAndRun(tester, vm.onContinue);

      _forgetInMemoryState();
      expect(
        coordinator.restore(),
        OnboardingFlowCoordinator.emailReactivateVerifyRoute,
      );
      expect(coordinator.newEmail, 'back@example.com');
    });

    testWidgets('a failed send saves nothing', (tester) async {
      // Server rate-limits the request.
      TrustworkApiService.instance.dio.httpClientAdapter = MockAdapter(
        (options) async => jsonBody(429, <String, Object>{'detail': 'wait'}),
      );
      final vm = EmailNewViewModel();
      addTearDown(vm.dispose);
      vm.emailController.text = 'new@example.com';

      await pumpAndRun(tester, vm.onContinue);

      _forgetInMemoryState();
      expect(coordinator.restore(), isNull);
    });

    testWidgets('resend asks the server for a new code and restarts the '
        'cooldown', (tester) async {
      coordinator.newEmail = 'new@example.com';
      final vm = EmailNewVerifyViewModel();

      // During the cooldown nothing is sent.
      await vm.onResend();
      expect(requests, isEmpty);

      await tester.pump(const Duration(seconds: 31));
      expect(vm.value.resendCooldown, 0);
      await pumpAndRun(tester, (_) => vm.onResend());

      final sends = requests.where((r) => r.path.endsWith('/auth/email/start'));
      expect(sends, hasLength(1));
      expect(sends.single.data.toString(), contains('new@example.com'));
      expect(vm.value.resendCooldown, greaterThan(25));
      expect(vm.value.error, isNull);
      // Stops the restarted cooldown timer before the test ends.
      vm.dispose();
      // The resume window restarts with the new code.
      _forgetInMemoryState();
      expect(
        coordinator.restore(),
        OnboardingFlowCoordinator.emailNewVerifyRoute,
      );
    });

    testWidgets('a failed resend shows the error and allows another try', (
      tester,
    ) async {
      TrustworkApiService.instance.dio.httpClientAdapter = MockAdapter(
        (options) async => jsonBody(429, <String, Object>{'detail': 'wait'}),
      );
      coordinator.newEmail = 'new@example.com';
      final vm = EmailReactivateVerifyViewModel();
      addTearDown(vm.dispose);

      await tester.pump(const Duration(seconds: 31));
      await pumpAndRun(tester, (_) => vm.onResend());

      expect(vm.value.error, isNotNull);
      expect(vm.value.isLoading, isFalse);
      expect(vm.value.resendCooldown, 0);
      _forgetInMemoryState();
      expect(coordinator.restore(), isNull);
    });

    testWidgets('completing verification clears the saved step', (
      tester,
    ) async {
      coordinator
        ..phoneNumber = '+420123456789'
        ..newEmail = 'new@example.com';
      await coordinator.saveCodeSent(
        route: OnboardingFlowCoordinator.emailNewVerifyRoute,
      );
      final vm = EmailNewVerifyViewModel();

      await pumpAndRun(tester, (context) => vm.onVerify(context, '123456'));
      expect(find.text('at /onboarding/welcome'), findsOneWidget);
      // Stops the resend-cooldown timer before the test ends.
      vm.dispose();

      _forgetInMemoryState();
      expect(coordinator.restore(), isNull);
    });
  });
}
