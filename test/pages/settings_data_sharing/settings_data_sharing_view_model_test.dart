import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/settings_data_sharing/settings_data_sharing_view.dart';
import 'package:fluffychat/pages/settings_data_sharing/view_model/settings_data_sharing_view_model.dart';
import 'package:fluffychat/utils/data_sharing/individual_sharing_store.dart';
import 'package:fluffychat/utils/data_sharing/shareable_field.dart';
import 'package:fluffychat/utils/data_sharing/sharing_levels.dart';
import 'package:fluffychat/utils/data_sharing/sharing_preferences_cache.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/widgets/trustwork/basic_button.dart';
import 'package:fluffychat/widgets/trustwork/setting_switch.dart';
import 'package:fluffychat/widgets/trustwork/upper_navbar.dart';
import 'package:fluffychat/widgets/view_model_builder.dart';
import '../../utils/trustwork_test_helpers.dart';

Map<String, dynamic> _wire(Map<ShareableField, bool> flags) => {
  for (final f in ShareableField.values) 'share_${f.wireId}': flags[f] ?? false,
};

Map<ShareableField, bool> _flags({
  bool country = false,
  bool state = false,
  bool street = false,
  bool streetFull = false,
  bool isAdult = false,
  bool decade = false,
  bool fullAge = false,
  bool nationalities = false,
}) => {
  ShareableField.country: country,
  ShareableField.state: state,
  ShareableField.street: street,
  ShareableField.streetFull: streetFull,
  ShareableField.isAdult: isAdult,
  ShareableField.decadeOfAge: decade,
  ShareableField.fullAge: fullAge,
  ShareableField.nationalities: nationalities,
};

/// Fake `/me/sharing-preferences`: GET returns [server], PUT stores the body
/// (or fails with [failPut]) and is recorded in [puts].
class _FakeServer {
  _FakeServer(this.server);

  Map<String, dynamic> server;
  bool failPut = false;
  final puts = <Map<String, dynamic>>[];

  void install() {
    TrustworkApiService.instance.dio.httpClientAdapter = MockAdapter((
      options,
    ) async {
      if (options.method == 'GET') return jsonBody(200, server);
      if (options.method == 'PUT') {
        final body = decodeRequestBody(options.data);
        puts.add(body);
        if (failPut) return jsonBody(500, {'detail': 'something broke'});
        server = body;
        return jsonBody(200, server);
      }
      return jsonBody(404, <String, dynamic>{});
    });
  }
}

Future<void> _until(bool Function() condition) async {
  for (var i = 0; i < 200 && !condition(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
  expect(condition(), isTrue);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    mockSecureStorage();
  });

  group('SharingLevels', () {
    test('toFlags/fromFlags round-trip every level combination', () {
      for (final a in AddressLevel.values) {
        for (final g in AgeLevel.values) {
          final flags = SharingLevels.toFlags(a, g);
          expect(flags[ShareableField.country], isTrue);
          expect(flags.containsKey(ShareableField.nationalities), isFalse);
          expect(
            flags[ShareableField.state],
            a.index >= AddressLevel.region.index,
          );
          expect(flags[ShareableField.isAdult], g == AgeLevel.isAdult);
          expect(flags[ShareableField.decadeOfAge], g == AgeLevel.decadeOfAge);
          expect(flags[ShareableField.fullAge], g == AgeLevel.fullAge);
          expect(SharingLevels.fromFlags(flags), (a, g));
          expect(SharingLevels.isCanonical(flags), isTrue);
        }
      }
    });

    test('legacy non-contiguous flags map up to the highest set level', () {
      final legacy = _flags(country: true, street: true, decade: true);
      expect(SharingLevels.fromFlags(legacy), (
        AddressLevel.street,
        AgeLevel.decadeOfAge,
      ));
      expect(SharingLevels.isCanonical(legacy), isFalse);
    });

    test('legacy cumulative age flags map to the highest age level', () {
      final legacy = _flags(country: true, isAdult: true, decade: true);
      expect(SharingLevels.fromFlags(legacy), (
        AddressLevel.country,
        AgeLevel.decadeOfAge,
      ));
      expect(SharingLevels.isCanonical(legacy), isFalse);
    });

    test('consent defaults cover age fields up to the saved level', () {
      final flags = _flags(country: true, state: true, decade: true);
      expect(
        SharingLevels.consentDefaults([
          ShareableField.state,
          ShareableField.street,
          ShareableField.isAdult,
          ShareableField.decadeOfAge,
          ShareableField.fullAge,
        ], flags),
        {
          ShareableField.state: true,
          ShareableField.street: false,
          ShareableField.isAdult: true,
          ShareableField.decadeOfAge: true,
          ShareableField.fullAge: false,
        },
      );
      expect(
        SharingLevels.consentDefaults([ShareableField.isAdult], _flags()),
        {ShareableField.isAdult: false},
      );
    });

    test('all-false server defaults are canonical (country only)', () {
      final defaults = _flags();
      expect(SharingLevels.fromFlags(defaults), (
        AddressLevel.country,
        AgeLevel.none,
      ));
      expect(SharingLevels.isCanonical(defaults), isTrue);
    });
  });

  group('SettingsDataSharingViewModel', () {
    Future<(SettingsDataSharingViewModel, _FakeServer)> load(
      Map<ShareableField, bool> server,
    ) async {
      final fake = _FakeServer(_wire(server))..install();
      final prefs = await SharedPreferences.getInstance();
      final vm = SettingsDataSharingViewModel(prefs);
      addTearDown(vm.dispose);
      await _until(() => !vm.value.loading);
      return (vm, fake);
    }

    test('loads levels and tracks dirty against the saved flags', () async {
      final (vm, _) = await load(
        _flags(country: true, state: true, isAdult: true),
      );
      expect(vm.value.address, AddressLevel.region);
      expect(vm.value.age, AgeLevel.isAdult);
      expect(vm.value.dirty, isFalse);

      vm.setAddressLevel(AddressLevel.streetFull);
      expect(vm.value.dirty, isTrue);
      vm.setAddressLevel(AddressLevel.region);
      expect(vm.value.dirty, isFalse);
    });

    test('row toggles pick one level', () async {
      final (vm, _) = await load(_flags());
      vm.toggleAddress(ShareableField.street, true);
      expect(vm.value.address, AddressLevel.street);
      vm.toggleAddress(ShareableField.state, true);
      expect(vm.value.address, AddressLevel.region);
      vm.toggleAddress(ShareableField.state, false);
      expect(vm.value.address, AddressLevel.country);
      vm.toggleAddress(ShareableField.streetFull, true);
      vm.toggleAddress(ShareableField.country, false);
      expect(vm.value.address, AddressLevel.streetFull);

      vm.toggleAge(ShareableField.fullAge, true);
      expect(vm.value.age, AgeLevel.fullAge);
      vm.toggleAge(ShareableField.decadeOfAge, true);
      expect(vm.value.age, AgeLevel.decadeOfAge);
      vm.toggleAge(ShareableField.decadeOfAge, false);
      expect(vm.value.age, AgeLevel.none);
      vm.toggleAge(null, false);
      expect(vm.value.age, AgeLevel.isAdult);
      vm.toggleAge(null, true);
      expect(vm.value.age, AgeLevel.none);
    });

    test('legacy flags load dirty', () async {
      final (vm, _) = await load(_flags(street: true));
      expect(vm.value.address, AddressLevel.street);
      expect(vm.value.dirty, isTrue);
    });

    test('save sends only the chosen age level', () async {
      final (vm, fake) = await load(_flags(nationalities: true));
      vm.setAddressLevel(AddressLevel.street);
      vm.setAgeLevel(AgeLevel.decadeOfAge);
      await vm.save();

      expect(fake.puts, hasLength(1));
      expect(
        fake.puts.single,
        _wire(
          _flags(
            country: true,
            state: true,
            street: true,
            decade: true,
            nationalities: true,
          ),
        ),
      );
      expect(vm.value.dirty, isFalse);
      expect(vm.value.saveError, isNull);
      final prefs = await SharedPreferences.getInstance();
      expect(
        SharingPreferencesCache.read(prefs)?[ShareableField.street],
        isTrue,
      );
    });

    test('save error keeps the draft and reports it', () async {
      final (vm, fake) = await load(_flags());
      fake.failPut = true;
      vm.setAgeLevel(AgeLevel.fullAge);
      await vm.save();

      expect(fake.puts, hasLength(1));
      expect(vm.value.age, AgeLevel.fullAge);
      expect(vm.value.dirty, isTrue);
      expect(vm.value.saving, isFalse);
      expect(vm.value.saveError, isNotNull);
    });

    test('individual levels use the contact override endpoint', () async {
      final global = _wire(_flags(country: true, isAdult: true));
      Map<String, dynamic>? override;
      final contactPuts = <Map<String, dynamic>>[];
      var globalPuts = 0;
      var deletes = 0;
      Map<String, dynamic> contactBody() => {
        'contact_matrix_id': '@bob:s',
        'is_override': override != null,
        'preferences': override ?? global,
      };
      TrustworkApiService.instance.dio.httpClientAdapter = MockAdapter((
        options,
      ) async {
        if (!options.path.contains('/contacts/')) {
          if (options.method == 'PUT') globalPuts++;
          return jsonBody(200, global);
        }
        if (options.method == 'DELETE') {
          deletes++;
          override = null;
          return jsonBody(204, <String, dynamic>{});
        }
        if (options.method == 'PUT') {
          final body = decodeRequestBody(options.data);
          contactPuts.add(body);
          override = body;
        }
        return jsonBody(200, contactBody());
      });
      final prefs = await SharedPreferences.getInstance();

      final vm = SettingsDataSharingViewModel(prefs, contactId: '@bob:s');
      addTearDown(vm.dispose);
      await _until(() => !vm.value.loading);
      expect(vm.value.age, AgeLevel.isAdult);
      expect(vm.value.dirty, isFalse);
      expect(vm.value.isOverride, isFalse);

      vm.setAgeLevel(AgeLevel.fullAge);
      await vm.save();
      expect(vm.value.saveError, isNull);
      expect(globalPuts, 0);
      expect(contactPuts, hasLength(1));
      expect(contactPuts.single['share_full_age'], isTrue);
      expect(vm.value.dirty, isFalse);
      expect(
        IndividualSharingStore.read(prefs, '@bob:s')?[ShareableField.fullAge],
        isTrue,
      );
      expect(IndividualSharingStore.read(prefs, '@carol:s'), isNull);
      expect(vm.value.isOverride, isTrue);

      await vm.resetToGeneral();
      expect(deletes, 1);
      expect(vm.value.saveError, isNull);
      expect(vm.value.isOverride, isFalse);
      expect(vm.value.age, AgeLevel.isAdult);
      expect(vm.value.dirty, isFalse);
      expect(IndividualSharingStore.read(prefs, '@bob:s'), isNull);

      // Override again, then reset on the server (e.g. from another device).
      vm.setAgeLevel(AgeLevel.fullAge);
      await vm.save();
      expect(vm.value.isOverride, isTrue);

      // Reset on the server (e.g. from another device): the cached override
      // shows first, then the refresh drops it back to the defaults.
      override = null;
      final reopened = SettingsDataSharingViewModel(prefs, contactId: '@bob:s');
      addTearDown(reopened.dispose);
      expect(reopened.value.age, AgeLevel.fullAge);
      await _until(() => reopened.value.age == AgeLevel.isAdult);
      expect(IndividualSharingStore.read(prefs, '@bob:s'), isNull);
    });
  });

  group('SettingsDataSharingView', () {
    Future<_FakeServer> pumpPage(WidgetTester tester) async {
      final fake = _FakeServer(_wire(_flags()))..install();
      final prefs = await SharedPreferences.getInstance();
      tester.view.physicalSize = const Size(393, 1400) * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        Builder(
          builder: (context) => MaterialApp(
            theme: FluffyThemes.buildTheme(context, Brightness.dark),
            localizationsDelegates: L10n.localizationsDelegates,
            supportedLocales: L10n.supportedLocales,
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        ViewModelBuilder<SettingsDataSharingViewModel>(
                          create: () => SettingsDataSharingViewModel(prefs),
                          builder: (context, vm, _) =>
                              SettingsDataSharingView(vm),
                        ),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return fake;
    }

    Finder switchIn(String sectionKey, int index) => find
        .descendant(
          of: find.byKey(Key(sectionKey)),
          matching: find.byType(SettingSwitch),
        )
        .at(index);

    bool switchOn(WidgetTester tester, Finder f) =>
        tester.widget<SettingSwitch>(f).value;

    bool saveEnabled(WidgetTester tester) =>
        tester
            .widget<BasicButton>(find.byKey(const Key('SharingDefaultsSave')))
            .onPressed !=
        null;

    testWidgets('switches pick one level and Save sends it', (tester) async {
      final fake = await pumpPage(tester);
      expect(saveEnabled(tester), isFalse);
      expect(find.text('THEY SEE: COUNTRY'), findsOneWidget);

      await tester.tap(switchIn('SharingDefaultsAddress', 2));
      await tester.pumpAndSettle();
      expect(switchOn(tester, switchIn('SharingDefaultsAddress', 0)), isTrue);
      expect(switchOn(tester, switchIn('SharingDefaultsAddress', 1)), isFalse);
      expect(switchOn(tester, switchIn('SharingDefaultsAddress', 2)), isTrue);
      expect(find.text('THEY SEE: COUNTRY, REGION & STREET'), findsOneWidget);
      expect(saveEnabled(tester), isTrue);

      // Age rows: Don't share, Adult, Decade of age, Age.
      await tester.tap(switchIn('SharingDefaultsAge', 2));
      await tester.pumpAndSettle();
      for (var i = 0; i < 4; i++) {
        expect(switchOn(tester, switchIn('SharingDefaultsAge', i)), i == 2);
      }

      await tester.tap(find.byKey(const Key('SharingDefaultsSave')));
      await tester.pumpAndSettle();
      expect(fake.puts, hasLength(1));
      expect(fake.puts.single['share_street'], isTrue);
      expect(fake.puts.single['share_state'], isTrue);
      expect(fake.puts.single['share_country'], isTrue);
      expect(fake.puts.single['share_decade_of_age'], isTrue);
      expect(fake.puts.single['share_is_adult'], isFalse);
      expect(saveEnabled(tester), isFalse);
    });

    testWidgets('back with unsaved changes asks to discard', (tester) async {
      await pumpPage(tester);
      await tester.tap(switchIn('SharingDefaultsAge', 2));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(UpperNavBarBackButton));
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);

      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsDataSharingView), findsNothing);
    });
  });
}
