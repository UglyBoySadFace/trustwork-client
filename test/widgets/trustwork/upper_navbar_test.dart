import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/widgets/trustwork/trustwork_logo_and_name.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'package:fluffychat/widgets/trustwork/upper_navbar.dart';
import '../../design_goldens/golden_harness.dart';
import 'trustwork_test_app.dart';

bool _hasIcon(WidgetTester tester, TwIconData icon) =>
    tester.widgetList<TwIcon>(find.byType(TwIcon)).any((i) => i.icon == icon);

void main() {
  testWidgets('UpperNavBar preferredSize follows the column-mode rule', (
    tester,
  ) async {
    const bar = UpperNavBar(variant: UpperNavBarVariant.logo);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.view.physicalSize = const Size(393, 852);
    expect(bar.preferredSize.height, UpperNavBar.height);
    expect(UpperNavBar.height, 48);
    tester.view.physicalSize = const Size(1200, 800);
    expect(bar.preferredSize.height, UpperNavBar.columnModeHeight);
    // The bottom adds to it.
    const withBottom = UpperNavBar(
      variant: UpperNavBarVariant.logo,
      bottom: PreferredSize(
        preferredSize: Size.fromHeight(10),
        child: SizedBox(),
      ),
    );
    tester.view.physicalSize = const Size(393, 852);
    expect(withBottom.preferredSize.height, UpperNavBar.height + 10);
  });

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

    testWidgets('UpperNavBar Figma geometry ($brightness)', (tester) async {
      // A chat-style bar as the Scaffold's app bar on a 393pt frame.
      await pumpDesignFrame(
        tester,
        Scaffold(
          appBar: UpperNavBar(
            variant: UpperNavBarVariant.sectionHead,
            title: 'Section Head',
            onBack: () {},
            onCall: () {},
            menu: IconButton(
              padding: EdgeInsets.zero,
              onPressed: () {},
              icon: const TwIcon(
                TwIcons.dotsVertical,
                size: UpperNavBar.menuIconSize,
              ),
            ),
          ),
        ),
        frame: const Size(393, 852),
        brightness: brightness,
      );
      Rect iconRect(TwIconData icon) => tester.getRect(
        find.byWidgetPredicate((w) => w is TwIcon && w.icon == icon),
      );
      // Every Figma `Upper NavBar` is 393×48.
      expect(tester.getSize(find.byType(AppBar)), const Size(393, 48));
      // The 24px arrow box centred in the 38pt slot: the glyph (x 2.75 in
      // its box) starts at 9.75, Figma 10.
      expect(iconRect(TwIcons.backArrow), const Rect.fromLTWH(7, 12, 24, 24));
      expect(tester.getTopLeft(find.text('Section Head')).dx, 38);
      // CALL 20×20 at x 323–343, y 14–34 of the row (57–77 in the frames).
      expect(iconRect(TwIcons.call), const Rect.fromLTWH(323, 14, 20, 20));
      // 3dots 5×23 at x 368.5, y 12.5 (Figma 368, 12).
      expect(
        iconRect(TwIcons.dotsVertical),
        const Rect.fromLTWH(368.5, 12.5, 5, 23),
      );
    });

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
