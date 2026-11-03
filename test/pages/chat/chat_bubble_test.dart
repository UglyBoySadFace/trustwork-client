import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/pages/chat/events/bubble_meta.dart';
import 'package:fluffychat/pages/chat/events/bubble_tail.dart';
import 'package:fluffychat/pages/chat/events/chat_bubble.dart';
import 'package:fluffychat/pages/chat/events/day_divider.dart';
import 'package:fluffychat/utils/contacts/contacts_cache.dart';
import '../../design_goldens/golden_harness.dart';

const _own = '@me:server';
const _contact = '@orel:server';
const _stranger = '@stranger:server';

/// Chat bubbles (plan 19, gate L6): tone by sender, colours, 8px corners
/// with a square tail corner, and the time row under the body.
void main() {
  // Sizes below are the design's, at text scale 1.0.
  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      AppSettings.fontSizeFactor.key: 1.0,
    });
    await AppSettings.init(loadWebConfigFile: false);
  });

  group('bubbleToneFor', () {
    late ContactsCache contacts;

    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        ContactsCache.storageKey: jsonEncode({_contact: 'Silný Orel'}),
      });
      contacts = ContactsCache()
        ..loadFromStore(await SharedPreferences.getInstance());
    });

    test('own messages', () {
      expect(
        bubbleToneFor(_own, ownUserId: _own, contacts: contacts),
        BubbleTone.own,
      );
    });

    test('an accepted contact', () {
      expect(
        bubbleToneFor(_contact, ownUserId: _own, contacts: contacts),
        BubbleTone.contact,
      );
    });

    test('anyone else, e.g. a group co-member or a pending requester', () {
      expect(
        bubbleToneFor(_stranger, ownUserId: _own, contacts: contacts),
        BubbleTone.unknown,
      );
    });

    test('own even when the own id is also cached as a contact', () {
      expect(
        bubbleToneFor(_contact, ownUserId: _contact, contacts: contacts),
        BubbleTone.own,
      );
    });
  });

  group('colours', () {
    final tokens = TrustworkTokens.dark;

    test('dark: navy own, INFO_CALL contact, composited orange unknown', () {
      expect(
        ChatBubble.colorFor(BubbleTone.own, tokens, Brightness.dark),
        TrustworkPalette.navy,
      );
      expect(
        ChatBubble.colorFor(BubbleTone.contact, tokens, Brightness.dark),
        const Color(0xFF3B5CB6),
      );
      final unknown = ChatBubble.colorFor(
        BubbleTone.unknown,
        tokens,
        Brightness.dark,
      );
      expect(unknown.a, 1);
      // The CHAT_unknown PNG reads #51281D at the bubble's top left.
      expect((unknown.r * 255).round(), closeTo(0x51, 4));
      expect((unknown.g * 255).round(), closeTo(0x28, 4));
      expect((unknown.b * 255).round(), closeTo(0x1D, 8));
    });

    test('light: white own bubble, incoming colours unchanged', () {
      final light = TrustworkTokens.light;
      expect(
        ChatBubble.colorFor(BubbleTone.own, light, Brightness.light),
        light.white,
      );
      expect(
        ChatBubble.foregroundFor(BubbleTone.own, light, Brightness.light),
        light.onSurfaceStrong,
      );
      for (final tone in [BubbleTone.contact, BubbleTone.unknown]) {
        expect(
          ChatBubble.colorFor(tone, light, Brightness.light),
          ChatBubble.colorFor(tone, tokens, Brightness.dark),
        );
        expect(
          ChatBubble.foregroundFor(tone, light, Brightness.light),
          light.white,
        );
      }
    });

    test('time: white on incoming, #636363 on own', () {
      expect(ChatBubble.timeColorFor(BubbleTone.contact, tokens), tokens.white);
      expect(ChatBubble.timeColorFor(BubbleTone.unknown, tokens), tokens.white);
      expect(
        ChatBubble.timeColorFor(BubbleTone.own, tokens),
        const Color(0xFF636363),
      );
    });

    test('body text is WhatsApp-sized regular text (16 at factor 1.3)', () {
      final style = ChatBubble.textStyle(tokens, color: tokens.white);
      expect(style.fontSize, closeTo(16 / 1.3, 0.001));
      expect(style.height, 1.3);
      expect(style.fontWeight, FontWeight.w400);
      expect(style.color, tokens.white);
    });
  });

  group('ChatBubble', () {
    Future<void> pump(WidgetTester tester, Widget child, Brightness b) =>
        pumpDesignFrame(
          tester,
          Scaffold(
            body: Align(alignment: Alignment.topLeft, child: child),
          ),
          frame: const Size(393, 300),
          brightness: b,
        );

    BoxDecoration decorationOf(WidgetTester tester) =>
        tester
                .widget<Container>(
                  find.descendant(
                    of: find.byType(ChatBubble),
                    matching: find.byWidgetPredicate(
                      (w) => w is Container && w.decoration is BoxDecoration,
                    ),
                  ),
                )
                .decoration!
            as BoxDecoration;

    for (final brightness in Brightness.values) {
      for (final tone in BubbleTone.values) {
        for (final tail in [true, false]) {
          testWidgets('$tone, tail: $tail ($brightness)', (tester) async {
            await pump(
              tester,
              ChatBubble(tone: tone, tail: tail, child: const Text('Ahoj')),
              brightness,
            );
            final tokens = TrustworkTokens.of(
              tester.element(find.byType(ChatBubble)),
            );
            final decoration = decorationOf(tester);
            final color = ChatBubble.colorFor(tone, tokens, brightness);
            expect(decoration.color, color);

            final radius = (decoration.borderRadius! as BorderRadiusDirectional)
                .resolve(TextDirection.ltr);
            const round = Radius.circular(ChatBubble.radius);
            final ownSide = tone == BubbleTone.own;
            expect(radius.topLeft, round);
            expect(radius.topRight, round);
            expect(radius.bottomLeft, tail && !ownSide ? Radius.zero : round);
            expect(radius.bottomRight, tail && ownSide ? Radius.zero : round);

            // The tail's slot is kept either way, so a group lines up.
            final bubbleRect = tester.getRect(find.byType(ChatBubble));
            final bodyRect = tester.getRect(
              find.byWidgetPredicate(
                (w) => w is Container && w.decoration is BoxDecoration,
              ),
            );
            expect(bubbleRect.width - bodyRect.width, BubbleTail.size);
            expect(
              ownSide ? bodyRect.left : bodyRect.left - BubbleTail.size,
              bubbleRect.left,
            );
            if (tail) {
              final painted = tester.widget<BubbleTail>(
                find.byType(BubbleTail),
              );
              expect(painted.color, color);
              expect(
                painted.side,
                ownSide ? BubbleTailSide.end : BubbleTailSide.start,
              );
              expect(
                tester.getBottomLeft(find.byType(BubbleTail)).dy,
                bodyRect.bottom,
              );
            } else {
              expect(find.byType(BubbleTail), findsNothing);
            }
          });
        }
      }
    }

    testWidgets('a long body wraps at 200px; the time sits bottom-end', (
      tester,
    ) async {
      await pump(
        tester,
        ChatBubble(
          tone: BubbleTone.contact,
          meta: const BubbleMeta(time: '18:56', tone: BubbleTone.contact),
          child: Text('Ahoj ' * 60),
        ),
        Brightness.dark,
      );
      final body = tester.getRect(find.byType(MetaFooter));
      expect(body.width, ChatBubble.maxTextWidth);
      final time = tester.getRect(find.byType(BubbleMeta));
      expect(time.right, body.right);
      expect(time.bottom, body.bottom);
      expect(
        time.top - tester.getRect(find.textContaining('Ahoj')).bottom,
        ChatBubble.contentGap,
      );
    });

    testWidgets('a short body hugs; the time keeps the end edge', (
      tester,
    ) async {
      await pump(
        tester,
        ChatBubble(
          tone: BubbleTone.own,
          meta: const BubbleMeta(
            time: '18:57',
            tone: BubbleTone.own,
            delivery: BubbleDelivery.sent,
          ),
          child: const Text('Ok'),
        ),
        Brightness.dark,
      );
      final body = tester.getRect(find.byType(MetaFooter));
      final text = tester.getRect(find.text('Ok'));
      final time = tester.getRect(find.byType(BubbleMeta));
      expect(body.width, lessThan(ChatBubble.maxTextWidth));
      expect(body.width, time.width);
      expect(text.left, body.left);
      expect(time.right, body.right);
    });
  });

  group('DayDivider', () {
    for (final brightness in Brightness.values) {
      testWidgets('two 80px lines around the 9/600 label ($brightness)', (
        tester,
      ) async {
        await pumpDesignFrame(
          tester,
          Scaffold(body: DayDivider(date: DateTime(2025, 10, 23, 18, 56))),
          frame: const Size(393, 100),
          brightness: brightness,
        );
        final label = tester.widget<Text>(find.text('Thu 23. 10.'));
        expect(label.style!.fontSize, DayDivider.labelFontSize);
        expect(label.style!.fontWeight, FontWeight.w600);
        final tokens = TrustworkTokens.of(
          tester.element(find.byType(DayDivider)),
        );
        expect(
          label.style!.color,
          DayDivider.labelColorFor(tokens, brightness),
        );
        final lines = find.byWidgetPredicate(
          (w) =>
              w is Container &&
              w.color == DayDivider.lineColorFor(tokens, brightness),
        );
        expect(lines, findsNWidgets(2));
        for (final line in [lines.at(0), lines.at(1)]) {
          expect(tester.getSize(line), const Size(DayDivider.lineWidth, 1));
        }
      });
    }
  });
}
