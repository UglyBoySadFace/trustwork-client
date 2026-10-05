import 'package:flutter/material.dart';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/pages/onboarding/onboarding_flow_coordinator.dart';
import 'package:fluffychat/pages/onboarding/phone/model/country_prefix.dart';
import 'package:fluffychat/pages/onboarding/phone/view_model/phone_view_model.dart';
import 'package:fluffychat/pages/onboarding/shared/grouped_digits_formatter.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import '../../utils/trustwork_test_helpers.dart';

void main() {
  // reset() also clears the saved onboarding step in the settings store.
  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await AppSettings.init(loadWebConfigFile: false);
  });

  group('PhoneViewModel.composeE164', () {
    test('joins the prefix with the grouped national number', () {
      expect(
        PhoneViewModel.composeE164(CountryPrefix.cz, '776 836 170'),
        '+420776836170',
      );
      expect(
        PhoneViewModel.composeE164(CountryPrefix.sk, '901-234-567'),
        '+421901234567',
      );
    });

    test('rejects empty, too short and too long numbers', () {
      expect(PhoneViewModel.composeE164(CountryPrefix.cz, ''), isNull);
      expect(PhoneViewModel.composeE164(CountryPrefix.cz, '12'), isNull);
      expect(
        PhoneViewModel.composeE164(CountryPrefix.cz, '1234567890123'),
        isNull,
      );
    });
  });

  group('GroupedDigitsFormatter', () {
    const formatter = GroupedDigitsFormatter(maxDigits: 6);

    TextEditingValue format(String text) => formatter.formatEditUpdate(
      TextEditingValue.empty,
      TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      ),
    );

    test('groups digits in threes and caps the length', () {
      expect(format('123987').text, '123 987');
      expect(format('12a39 8745').text, '123 987');
      expect(format('1234').selection.baseOffset, 5);
    });
  });

  test('isValid follows the prefix and the national number', () {
    final viewModel = PhoneViewModel();
    addTearDown(viewModel.dispose);
    expect(viewModel.value.prefix, CountryPrefix.cz);
    expect(viewModel.value.isValid, isFalse);

    viewModel.phoneController.text = '776 836 170';
    expect(viewModel.value.isValid, isTrue);
    expect(viewModel.e164, '+420776836170');

    viewModel.onPrefixChanged(CountryPrefix.sk);
    expect(viewModel.e164, '+421776836170');
  });

  group('onContinue', () {
    late HttpClientAdapter originalAdapter;
    final requestedPhones = <String>[];

    setUp(() {
      originalAdapter = TrustworkApiService.instance.dio.httpClientAdapter;
      requestedPhones.clear();
      OnboardingFlowCoordinator.instance.reset();
    });

    tearDown(() {
      TrustworkApiService.instance.dio.httpClientAdapter = originalAdapter;
      OnboardingFlowCoordinator.instance.reset();
    });

    void mockCheck(int status, Map<String, Object> body) {
      TrustworkApiService.instance.dio.httpClientAdapter = MockAdapter((
        options,
      ) async {
        if (options.path.endsWith('/auth/phone/check')) {
          requestedPhones.add(options.queryParameters['phone'] as String);
          return jsonBody(status, body);
        }
        return jsonBody(404, <String, Object>{});
      });
    }

    Future<PhoneViewModel> pumpAndContinue(WidgetTester tester) async {
      final viewModel = PhoneViewModel();
      addTearDown(viewModel.dispose);
      viewModel.phoneController.text = '776 836 170';
      final router = GoRouter(
        initialLocation: '/onboarding/phone',
        routes: [
          GoRoute(
            path: '/onboarding/phone',
            builder: (context, _) => Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => viewModel.onContinue(context),
                  child: const Text('continue'),
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/onboarding/account-exists',
            builder: (_, _) => const Text('account-exists'),
          ),
          GoRoute(
            path: '/onboarding/email-new',
            builder: (_, _) => const Text('email-new'),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.tap(find.text('continue'));
      await tester.pumpAndSettle();
      return viewModel;
    }

    testWidgets('registered number goes to account-exists', (tester) async {
      mockCheck(200, {'phone': '+420776836170', 'registered': true});
      await pumpAndContinue(tester);
      expect(requestedPhones, ['+420776836170']);
      expect(find.text('account-exists'), findsOneWidget);
      expect(OnboardingFlowCoordinator.instance.phoneNumber, '+420776836170');
      expect(OnboardingFlowCoordinator.instance.isRegistered, isTrue);
    });

    testWidgets('new number goes to email-new', (tester) async {
      mockCheck(200, {'phone': '+420776836170', 'registered': false});
      await pumpAndContinue(tester);
      expect(find.text('email-new'), findsOneWidget);
      expect(OnboardingFlowCoordinator.instance.isRegistered, isFalse);
    });

    testWidgets('API error stays on the page with the message', (tester) async {
      mockCheck(500, {'detail': 'boom'});
      final viewModel = await pumpAndContinue(tester);
      expect(find.text('continue'), findsOneWidget);
      expect(viewModel.value.isLoading, isFalse);
      expect(viewModel.value.error, 'boom');
    });
  });
}
