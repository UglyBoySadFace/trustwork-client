import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/pages/chat/events/bubble_meta.dart';
import 'package:fluffychat/pages/chat/events/chat_bubble.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import '../../design_goldens/golden_harness.dart';
import '../../utils/test_client.dart';

const _partner = '@orel:server';
const _other = '@third:server';

/// Read state in own bubbles (plan 19 step 3): the double tick turns blue
/// once the other side's `m.read` receipt is at or after the message.
void main() {
  late Client client;
  var counter = 0;

  setUpAll(() async {
    // Sizes below are the design's, at text scale 1.0.
    SharedPreferences.setMockInitialValues(<String, Object>{
      AppSettings.fontSizeFactor.key: 1.0,
    });
    await AppSettings.init(loadWebConfigFile: false);
    client = await prepareTestClient(loggedIn: true);
    for (var i = 0; i < 200 && client.prevBatch == null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    client.backgroundSync = false;
  });

  /// A room whose other users' latest receipts are [receipts]
  /// (user → (event id, ts)). [direct] marks it as a DM with [_partner].
  Room room(
    Map<String, (String, int)> receipts, {
    bool direct = true,
    bool mainThread = false,
  }) {
    final room = Room(
      id: '!meta${counter++}:server',
      client: client,
      receiptState: LatestReceiptState.fromJson({
        mainThread ? 'main' : 'global': {
          'others': {
            for (final MapEntry(key: user, value: (eventId, ts))
                in receipts.entries)
              user: {'e': eventId, 'ts': ts},
          },
        },
      }),
    );
    final previous = client.accountData['m.direct'];
    if (direct) {
      client.accountData['m.direct'] = BasicEvent(
        type: 'm.direct',
        content: {
          ...?previous?.content,
          _partner: [room.id],
        },
      );
      addTearDown(() {
        if (previous == null) {
          client.accountData.remove('m.direct');
        } else {
          client.accountData['m.direct'] = previous;
        }
      });
    }
    return room;
  }

  Event message(
    Room room,
    String id, {
    String? sender,
    int minute = 0,
    EventStatus status = EventStatus.synced,
  }) => Event(
    content: <String, dynamic>{'msgtype': 'm.text', 'body': id},
    type: EventTypes.Message,
    eventId: id,
    senderId: sender ?? client.userID!,
    originServerTs: DateTime(2025, 10, 23, 18, minute),
    status: status,
    room: room,
  );

  int ts(int minute) =>
      DateTime(2025, 10, 23, 18, minute).millisecondsSinceEpoch;

  group('isReadByOthers', () {
    test('the partner read exactly this message', () {
      final r = room({_partner: (r'$a', ts(58))});
      final a = message(r, r'$a', minute: 57);
      expect(isReadByOthers(a, events: [a]), isTrue);
    });

    test('the partner read a newer event', () {
      final r = room({_partner: (r'$b', ts(59))});
      final a = message(r, r'$a', minute: 57);
      final b = message(r, r'$b', sender: _partner, minute: 58);
      // Newest first, as in the timeline.
      expect(isReadByOthers(a, events: [b, a]), isTrue);
    });

    test('the partner read only an older event', () {
      final r = room({_partner: (r'$a', ts(58))});
      final a = message(r, r'$a', minute: 57);
      final b = message(r, r'$b', minute: 59);
      expect(isReadByOthers(b, events: [b, a]), isFalse);
      expect(isReadByOthers(a, events: [b, a]), isTrue);
    });

    test('no receipt at all', () {
      final r = room({});
      final a = message(r, r'$a');
      expect(isReadByOthers(a, events: [a]), isFalse);
    });

    test('in a DM only the partner counts', () {
      final r = room({_other: (r'$a', ts(58))});
      final a = message(r, r'$a', minute: 57);
      expect(isReadByOthers(a, events: [a]), isFalse);
    });

    test('in a group any other member counts', () {
      final r = room({_other: (r'$a', ts(58))}, direct: false);
      final a = message(r, r'$a', minute: 57);
      expect(isReadByOthers(a, events: [a]), isTrue);
    });

    test('a main-thread receipt counts too', () {
      final r = room({_partner: (r'$a', ts(58))}, mainThread: true);
      final a = message(r, r'$a', minute: 57);
      expect(isReadByOthers(a, events: [a]), isTrue);
    });

    test('receipt event not loaded: its timestamp decides', () {
      final later = room({_partner: (r'$gone', ts(59))});
      final a = message(later, r'$a', minute: 57);
      expect(isReadByOthers(a, events: [a]), isTrue);

      final earlier = room({_partner: (r'$gone', ts(50))});
      final b = message(earlier, r'$b', minute: 57);
      expect(isReadByOthers(b, events: [b]), isFalse);
    });
  });

  group('bubbleDeliveryOf', () {
    test('incoming messages have no delivery state', () {
      final r = room({_partner: (r'$a', ts(58))});
      final a = message(r, r'$a', sender: _partner);
      expect(bubbleDeliveryOf(a, events: [a]), BubbleDelivery.none);
    });

    test('own: read, sent, error, and text still sending', () {
      final r = room({_partner: (r'$a', ts(58))});
      final a = message(r, r'$a', minute: 57);
      final b = message(r, r'$b', minute: 59);
      expect(bubbleDeliveryOf(a, events: [b, a]), BubbleDelivery.read);
      expect(bubbleDeliveryOf(b, events: [b, a]), BubbleDelivery.sent);
      final failed = message(r, r'$c', status: EventStatus.error);
      expect(bubbleDeliveryOf(failed, events: [failed]), BubbleDelivery.error);
      final sending = message(r, r'$d', status: EventStatus.sending);
      expect(bubbleDeliveryOf(sending, events: [sending]), BubbleDelivery.none);
    });

    test('own file upload in flight: spinner', () {
      final r = room({});
      final upload = Event(
        content: <String, dynamic>{'msgtype': 'm.file', 'body': 'a.pdf'},
        type: EventTypes.Message,
        eventId: r'$upload',
        senderId: client.userID!,
        originServerTs: DateTime(2025, 10, 23),
        status: EventStatus.sending,
        unsigned: {fileSendingStatusKey: FileSendingStatus.uploading.name},
        room: r,
      );
      expect(
        bubbleDeliveryOf(upload, events: [upload]),
        BubbleDelivery.sending,
      );
    });
  });

  group('BubbleMeta', () {
    Future<TrustworkTokens> pump(
      WidgetTester tester,
      BubbleMeta meta,
      Brightness brightness,
    ) async {
      await pumpDesignFrame(
        tester,
        // Frozen tickers: the sending spinner would never settle.
        TickerMode(
          enabled: false,
          child: Scaffold(body: Center(child: meta)),
        ),
        frame: const Size(200, 100),
        brightness: brightness,
      );
      return TrustworkTokens.of(tester.element(find.byType(BubbleMeta)));
    }

    for (final brightness in Brightness.values) {
      testWidgets('ticks: blue when read, grey otherwise ($brightness)', (
        tester,
      ) async {
        var tokens = await pump(
          tester,
          const BubbleMeta(
            time: '18:57',
            tone: BubbleTone.own,
            delivery: BubbleDelivery.read,
          ),
          brightness,
        );
        var tick = tester.widget<TwIcon>(find.byType(TwIcon));
        expect(tick.icon, TwIcons.checkDouble);
        expect(tick.size, BubbleMeta.tickSize);
        expect(tick.color, tokens.infoCall);
        final time = tester.widget<Text>(find.text('18:57'));
        expect(time.style!.fontSize, BubbleMeta.fontSize);
        expect(time.style!.fontWeight, FontWeight.w400);
        expect(time.style!.color, tokens.neutralDark2);

        tokens = await pump(
          tester,
          const BubbleMeta(
            time: '18:59',
            tone: BubbleTone.own,
            delivery: BubbleDelivery.sent,
          ),
          brightness,
        );
        tick = tester.widget<TwIcon>(find.byType(TwIcon));
        expect(tick.color, tokens.neutralDark2);
      });

      testWidgets('incoming: white time, no tick ($brightness)', (
        tester,
      ) async {
        final tokens = await pump(
          tester,
          const BubbleMeta(time: '18:56', tone: BubbleTone.contact),
          brightness,
        );
        expect(find.byType(TwIcon), findsNothing);
        expect(
          tester.widget<Text>(find.text('18:56')).style!.color,
          tokens.white,
        );
      });

      testWidgets('sending spinner and error icon take the tick slot '
          '($brightness)', (tester) async {
        await pump(
          tester,
          const BubbleMeta(
            time: '18:59',
            tone: BubbleTone.own,
            delivery: BubbleDelivery.sending,
          ),
          brightness,
        );
        expect(find.byType(TwIcon), findsNothing);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        final tokens = await pump(
          tester,
          const BubbleMeta(
            time: '18:59',
            tone: BubbleTone.own,
            delivery: BubbleDelivery.error,
          ),
          brightness,
        );
        expect(find.byType(TwIcon), findsNothing);
        expect(tester.widget<Icon>(find.byType(Icon)).color, tokens.decline);
      });
    }
  });
}
