import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/widgets/trustwork/trustwork_logo_and_name.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'package:fluffychat/widgets/trustwork/upper_navbar.dart';
import 'trustwork_test_app.dart';

bool _hasIcon(WidgetTester tester, TwIconData icon) =>
    tester.widgetList<TwIcon>(find.byType(TwIcon)).any((i) => i.icon == icon);

void main() {
  for (final brightness in componentBrightnesses) {
    for (final variant in UpperNavBarVariant.values) {
      testWidgets('UpperNavBar $variant with actions ($brightness)', (
        tester,
      ) async {
        var backs = 0, searches = 0, calls = 0;
        await pumpComponent(
          tester,
          SizedBox(
            width: 393,
            child: UpperNavBar(
              variant: variant,
              title: 'Section Head',
              onBack: () => backs++,
              onSearch: () => searches++,
              onCall: () => calls++,
              menu: const Icon(Icons.more_vert, key: Key('menu')),
              searchField: const Text('field'),
            ),
          ),
          brightness: brightness,
        );
        final tokens = TrustworkTokens.of(
          tester.element(find.byType(UpperNavBar)),
        );
        final appBar = tester.widget<AppBar>(find.byType(AppBar));
        expect(
          appBar.foregroundColor,
          UpperNavBar.foregroundFor(tokens, brightness),
        );
        expect(appBar.toolbarHeight, UpperNavBar.height);

        final isLogo =
            variant == UpperNavBarVariant.logo ||
            variant == UpperNavBarVariant.logoSearch;
        expect(
          find.byType(TrustworkLogoAndName),
          isLogo ? findsOneWidget : findsNothing,
        );
        expect(
          find.text('field'),
          variant == UpperNavBarVariant.search ? findsOneWidget : findsNothing,
        );

        final hasBack = !isLogo && variant != UpperNavBarVariant.search;
        expect(_hasIcon(tester, TwIcons.backArrow), hasBack);
        expect(
          find.text('Section Head'),
          hasBack ? findsOneWidget : findsNothing,
        );
        expect(
          _hasIcon(tester, TwIcons.settings),
          variant == UpperNavBarVariant.settingsHead,
        );

        final hasSearch = variant == UpperNavBarVariant.logoSearch;
        expect(_hasIcon(tester, TwIcons.search), hasSearch);

        final hasCall =
            hasBack && variant != UpperNavBarVariant.sectionHeadPlain;
        expect(_hasIcon(tester, TwIcons.call), hasCall);

        final hasMenu =
            variant != UpperNavBarVariant.logo &&
            variant != UpperNavBarVariant.search;
        expect(
          find.byKey(const Key('menu')),
          hasMenu ? findsOneWidget : findsNothing,
        );

        if (hasBack) {
          await tester.tap(find.byType(UpperNavBarBackButton));
          expect(backs, 1);
        }
        if (hasSearch) {
          await tester.tap(find.byTooltip('Search'));
          expect(searches, 1);
        }
        if (hasCall) {
          await tester.tap(find.byTooltip('Place call'));
          expect(calls, 1);
        }
      });

      testWidgets('UpperNavBar $variant hides null actions ($brightness)', (
        tester,
      ) async {
        await pumpComponent(
          tester,
          SizedBox(
            width: 393,
            child: UpperNavBar(variant: variant, title: 'Section Head'),
          ),
          brightness: brightness,
        );
        expect(_hasIcon(tester, TwIcons.backArrow), isFalse);
        expect(_hasIcon(tester, TwIcons.search), isFalse);
        expect(_hasIcon(tester, TwIcons.call), isFalse);
        expect(find.byType(UpperNavBarBackButton), findsNothing);
      });
    }

    testWidgets('UpperNavBar contact leading + sliver ($brightness)', (
      tester,
    ) async {
      await pumpComponent(
        tester,
        SizedBox(
          width: 393,
          height: 300,
          child: CustomScrollView(
            slivers: [
              const UpperNavBar(
                variant: UpperNavBarVariant.contact,
                leading: Text('Combo'),
                extraActions: [Icon(Icons.lock, key: Key('extra'))],
              ).sliver(),
              const SliverToBoxAdapter(child: SizedBox(height: 600)),
            ],
          ),
        ),
        brightness: brightness,
      );
      expect(find.byType(SliverAppBar), findsOneWidget);
      expect(find.text('Combo'), findsOneWidget);
      expect(find.byKey(const Key('extra')), findsOneWidget);
    });
  }
}
