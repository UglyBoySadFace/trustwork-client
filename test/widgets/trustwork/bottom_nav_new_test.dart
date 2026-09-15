import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/pages/chat_list/unread_bubble.dart';
import 'package:fluffychat/widgets/trustwork/bottom_nav_new.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'trustwork_test_app.dart';

void main() {
  for (final brightness in componentBrightnesses) {
    for (final current in BottomTab.values) {
      testWidgets('BottomNavNew $current ($brightness)', (tester) async {
        final selected = <BottomTab>[];
        await pumpComponent(
          tester,
          BottomNavNew(current: current, chatsBadge: 3, onSelect: selected.add),
          brightness: brightness,
        );
        final tokens = TrustworkTokens.of(
          tester.element(find.byType(BottomNavNew)),
        );

        expect(find.byType(NavTabButton), findsNWidgets(3));
        expect(
          tester.getSize(find.byType(BottomNavNew)).height,
          BottomNavNew.height,
        );
        final bar = tester.widget<ColoredBox>(
          find
              .descendant(
                of: find.byType(BottomNavNew),
                matching: find.byType(ColoredBox),
              )
              .first,
        );
        expect(bar.color, tokens.navBarBottom);

        for (final tab in BottomTab.values) {
          final label = switch (tab) {
            BottomTab.calls => 'Calls',
            BottomTab.chats => 'Chats',
            BottomTab.myInfo => 'My Info',
          };
          final button = find.widgetWithText(NavTabButton, label);
          expect(button, findsOneWidget);
          expect(tester.widget<NavTabButton>(button).selected, tab == current);
          final color = NavTabButton.colorFor(
            tokens,
            brightness,
            selected: tab == current,
          );
          expect(tester.widget<Text>(find.text(label)).style!.color, color);
          final icon = tester.widget<TwIcon>(
            find.descendant(of: button, matching: find.byType(TwIcon)),
          );
          expect(icon.icon, BottomNavNew.iconFor(tab));
          expect(icon.color, color);
        }

        // Unread pill only on Chats.
        expect(
          find.descendant(
            of: find.widgetWithText(NavTabButton, 'Chats'),
            matching: find.byType(UnreadBubble),
          ),
          findsOneWidget,
        );
        expect(find.byType(UnreadBubble), findsOneWidget);

        // Btn_HGL_shape shows while pressed.
        expect(find.byKey(const Key('NavTabButtonHighlight')), findsNothing);
        final gesture = await tester.startGesture(
          tester.getCenter(find.text('My Info')),
        );
        await tester.pump();
        final highlight = find.byKey(const Key('NavTabButtonHighlight'));
        expect(highlight, findsOneWidget);
        expect(tester.getSize(highlight), NavTabButton.highlightSize);
        await gesture.up();
        await tester.pump();
        expect(find.byKey(const Key('NavTabButtonHighlight')), findsNothing);

        await tester.tap(find.text('Calls'));
        expect(selected, [BottomTab.myInfo, BottomTab.calls]);
      });
    }
  }

  testWidgets('BottomNavNew hides the badge at zero', (tester) async {
    await pumpComponent(
      tester,
      BottomNavNew(current: BottomTab.chats, onSelect: (_) {}),
    );
    expect(find.byType(UnreadBubble), findsNothing);
  });
}
