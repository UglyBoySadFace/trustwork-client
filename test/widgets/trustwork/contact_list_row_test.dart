import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/pages/chat_list/unread_bubble.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/trustwork/contact_list_row.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'trustwork_test_app.dart';

void main() {
  Widget row({
    bool unknown = false,
    int unread = 0,
    ContactListTrailing trailing = ContactListTrailing.date,
    Widget? trailingOverride,
    List<Widget> statusIcons = const [],
    VoidCallback? onTap,
    VoidCallback? onLongPress,
    bool selected = false,
  }) => SizedBox(
    width: 393,
    child: ContactListRow(
      avatar: Avatar(
        size: AvatarSize.list.dimension,
        identity: unknown ? AvatarIdentity.unknown : AvatarIdentity.known,
        unknownStyle: AvatarUnknownStyle.ringed,
      ),
      name: 'John Doe',
      preview: 'What was last action with the contact',
      dateLabel: 'Yesterday',
      unreadCount: unread,
      unknown: unknown,
      trailing: trailing,
      trailingOverride: trailingOverride,
      statusIcons: statusIcons,
      onTap: onTap,
      onLongPress: onLongPress,
      selected: selected,
    ),
  );

  for (final brightness in componentBrightnesses) {
    for (final trailing in ContactListTrailing.values) {
      for (final unknown in [false, true]) {
        for (final unread in [0, 2]) {
          testWidgets(
            'ContactListRow $trailing unknown=$unknown unread=$unread '
            '($brightness)',
            (tester) async {
              await pumpComponent(
                tester,
                row(unknown: unknown, unread: unread, trailing: trailing),
                brightness: brightness,
              );
              expect(tester.takeException(), isNull);
              final tokens = TrustworkTokens.of(
                tester.element(find.byType(ContactListRow)),
              );

              final name = find.text(
                unknown ? 'John Doe (unknown)' : 'John Doe',
                findRichText: true,
              );
              expect(name, findsOneWidget);
              expect(
                tester.widget<RichText>(name).text.style!.color,
                ContactListRow.nameColorFor(tokens, unknown: unknown),
              );
              expect(
                find.text('What was last action with the contact'),
                findsOneWidget,
              );
              expect(
                find.text('Yesterday'),
                trailing == ContactListTrailing.date
                    ? findsOneWidget
                    : findsNothing,
              );
              expect(
                find.byWidgetPredicate(
                  (w) => w is TwIcon && w.icon == TwIcons.call,
                ),
                trailing == ContactListTrailing.call
                    ? findsOneWidget
                    : findsNothing,
              );
              expect(
                find.text('2'),
                unread > 0 ? findsOneWidget : findsNothing,
              );
              if (unread > 0) {
                final bubble = tester.widget<UnreadBubble>(
                  find.byType(UnreadBubble),
                );
                expect(bubble.orange, unknown);
              }
              final avatar = tester.widget<Avatar>(find.byType(Avatar));
              expect(
                avatar.identity,
                unknown ? AvatarIdentity.unknown : AvatarIdentity.known,
              );
            },
          );
        }
      }
    }
  }

  testWidgets('trailingOverride replaces date and call', (tester) async {
    await pumpComponent(
      tester,
      row(
        trailing: ContactListTrailing.call,
        trailingOverride: const Text('switch'),
      ),
    );
    expect(find.text('switch'), findsOneWidget);
    expect(find.text('Yesterday'), findsNothing);
    expect(
      find.byWidgetPredicate((w) => w is TwIcon && w.icon == TwIcons.call),
      findsNothing,
    );
  });

  testWidgets('status icons, taps and selection', (tester) async {
    var taps = 0;
    var longPresses = 0;
    await pumpComponent(
      tester,
      row(
        statusIcons: const [Icon(Icons.push_pin, size: 16)],
        onTap: () => taps++,
        onLongPress: () => longPresses++,
        selected: true,
      ),
      brightness: Brightness.light,
    );
    expect(find.byIcon(Icons.push_pin), findsOneWidget);
    await tester.tap(find.byType(ContactListRow));
    await tester.longPress(find.byType(ContactListRow));
    expect(taps, 1);
    expect(longPresses, 1);
    final material = tester.widget<Material>(
      find
          .descendant(
            of: find.byType(ContactListRow),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(
      material.color,
      Theme.of(
        tester.element(find.byType(ContactListRow)),
      ).colorScheme.secondaryContainer,
    );
  });

  testWidgets('previewOverride inherits the preview style', (tester) async {
    await pumpComponent(
      tester,
      const SizedBox(
        width: 393,
        child: ContactListRow(
          avatar: SizedBox(width: 45, height: 45),
          name: 'Jan',
          preview: 'ignored',
          previewOverride: Text('typing…'),
        ),
      ),
    );
    expect(find.text('ignored'), findsNothing);
    final tokens = TrustworkTokens.of(
      tester.element(find.byType(ContactListRow)),
    );
    final style = DefaultTextStyle.of(tester.element(find.text('typing…')));
    expect(style.style.color, ContactListRow.secondaryColorFor(tokens));
    expect(style.maxLines, 2);
  });

  for (final brightness in componentBrightnesses) {
    for (final orange in [false, true]) {
      testWidgets('UnreadBubble.count orange=$orange ($brightness)', (
        tester,
      ) async {
        await pumpComponent(
          tester,
          UnreadBubble.count(3, orange: orange),
          brightness: brightness,
        );
        expect(find.text('3'), findsOneWidget);
        final tokens = TrustworkTokens.of(
          tester.element(find.byType(UnreadBubble)),
        );
        final container = tester.widget<AnimatedContainer>(
          find.byType(AnimatedContainer),
        );
        final decoration = container.decoration! as BoxDecoration;
        expect(decoration.gradient, orange ? tokens.orangeGrad : null);
      });
    }
  }

  testWidgets('UnreadBubble.count 0 is hidden', (tester) async {
    await pumpComponent(tester, UnreadBubble.count(0));
    expect(find.text('0'), findsNothing);
    expect(tester.getSize(find.byType(UnreadBubble)).height, 0);
  });
}
