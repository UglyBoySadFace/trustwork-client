import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/pages/settings_data_sharing/settings_data_sharing_view.dart';
import 'package:fluffychat/pages/settings_data_sharing/view_model/settings_data_sharing_view_model.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/widgets/view_model_builder.dart';
import '../utils/trustwork_test_helpers.dart';
import 'golden_harness.dart';

/// Dark-5 frame size; Light-7 reuses it because it renders the Dark-5 layout.
const sharingDefaultsFrame = Size(393, 1067);

const _serverDefaults = <String, dynamic>{
  'share_country': false,
  'share_state': false,
  'share_street': false,
  'share_street_full': false,
  'share_full_age': false,
  'share_decade_of_age': false,
  'share_is_adult': false,
  'share_nationalities': false,
};

/// Pumps the sharing defaults screen with address level = country and age
/// level = none (server defaults) and compares it with `goldens/<slug>.png`.
void sharingDefaultsGoldenTest(String slug, Brightness brightness) {
  testWidgets(slug, (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    mockSecureStorage();
    TrustworkApiService.instance.dio.httpClientAdapter = MockAdapter(
      (options) async => jsonBody(200, _serverDefaults),
    );
    final prefs = await SharedPreferences.getInstance();

    await pumpDesignFrame(
      tester,
      ViewModelBuilder<SettingsDataSharingViewModel>(
        create: () => SettingsDataSharingViewModel(prefs),
        builder: (context, vm, _) => SettingsDataSharingView(vm),
      ),
      frame: sharingDefaultsFrame,
      brightness: brightness,
    );

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$slug.png'),
    );
  });
}
