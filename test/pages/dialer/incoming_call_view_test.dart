import 'package:flutter/material.dart';

import 'package:api_client/api_client.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/pages/dialer/view_model/caller_identity_view_model.dart';
import 'package:fluffychat/pages/dialer/view_model/info_request_view_model.dart';
import 'package:fluffychat/pages/dialer/widgets/incoming_call_view.dart';
import 'package:fluffychat/widgets/trustwork/basic_button.dart';
import 'package:fluffychat/widgets/trustwork/call_button.dart';
import 'package:fluffychat/widgets/trustwork/chat_start.dart';
import '../../design_goldens/golden_harness.dart';

const _peer = '@u420776836170:trustwork.onmatrix.chat';

CallerIdentity _identity({required bool isContact}) => CallerIdentity(
  peerMxid: _peer,
  name: isContact ? 'Alice Contact' : 'Jan Novák',
  trustworkId: '420 776 836 170',
  isContact: isContact,
  isOutgoing: false,
);

void main() {
  for (final brightness in [Brightness.light, Brightness.dark]) {
    testWidgets('Message is never built for a stranger ($brightness)', (
      tester,
    ) async {
      var messages = 0;
      await pumpDesignFrame(
        tester,
        Scaffold(
          body: IncomingCallView(
            identity: _identity(isContact: false),
            onDecline: () {},
            onAnswer: () {},
            onRequestInfo: () {},
            // Even with a callback, a stranger gets no Message control.
            onMessage: () => messages++,
            sharedData: SharedData((b) => b..fullAge = 47),
          ),
        ),
        frame: const Size(393, 852),
        brightness: brightness,
      );
      expect(find.byType(ChatStart), findsNothing);
      expect(find.byKey(const Key('IncomingCallMessage')), findsNothing);
      expect(find.text('Message'), findsNothing);
      expect(
        find.byKey(const Key('CallerHeaderNotContactBadge')),
        findsOneWidget,
      );
      expect(find.text('Jan Novák'), findsOneWidget);
      expect(find.text('TRUSTWORK ID: 420 776 836 170'), findsOneWidget);
      expect(find.byKey(const Key('CallerSharesCard')), findsOneWidget);
      expect(messages, 0);
    });
  }

  testWidgets('contacts get Message; callbacks are wired', (tester) async {
    var messages = 0;
    var infos = 0;
    var declines = 0;
    var answers = 0;
    await pumpDesignFrame(
      tester,
      Scaffold(
        body: IncomingCallView(
          identity: _identity(isContact: true),
          onDecline: () => declines++,
          onAnswer: () => answers++,
          onRequestInfo: () => infos++,
          onMessage: () => messages++,
        ),
      ),
      frame: const Size(393, 852),
    );
    expect(find.byKey(const Key('IncomingCallMessage')), findsOneWidget);
    expect(
      find.byKey(const Key('CallerHeaderNotContactBadge')),
      findsNothing,
    );
    expect(find.byKey(const Key('CallerSharesCard')), findsNothing);
    await tester.tap(find.byKey(const Key('IncomingCallMessage')));
    await tester.tap(find.byKey(const Key('IncomingCallRequestInfo')));
    Finder disc(String caption) => find.descendant(
      of: find.widgetWithText(CallButton, caption),
      matching: find.byType(InkWell),
    );
    await tester.tap(disc('Decline'));
    await tester.tap(disc('Accept'));
    expect((messages, infos, declines, answers), (1, 1, 1, 1));
  });

  testWidgets('a null onAnswer disables Accept (double-tap guard)', (
    tester,
  ) async {
    await pumpDesignFrame(
      tester,
      Scaffold(
        body: IncomingCallView(
          identity: _identity(isContact: false),
          onDecline: () {},
          onAnswer: null,
        ),
      ),
      frame: const Size(393, 852),
    );
    final accept = tester
        .widgetList<CallButton>(find.byType(CallButton))
        .firstWhere((b) => b.kind == CallButtonKind.accept);
    expect(accept.onPressed, isNull);
    expect(find.byKey(const Key('IncomingCallRequestInfo')), findsNothing);
  });

  testWidgets('waiting for the caller: pill disabled, status on the screen', (
    tester,
  ) async {
    var infos = 0;
    await pumpDesignFrame(
      tester,
      Scaffold(
        body: IncomingCallView(
          identity: _identity(isContact: false),
          onDecline: () {},
          onAnswer: () {},
          onRequestInfo: () => infos++,
          infoRequestStatus: InfoRequestStatus.waiting,
        ),
      ),
      frame: const Size(393, 852),
    );
    final pill = tester.widget<BasicButton>(
      find.byKey(const Key('IncomingCallRequestInfo')),
    );
    expect(pill.onPressed, isNull);
    expect(pill.label, 'Waiting for response…');
    expect(
      find.text('The caller is being asked to share these details.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('IncomingCallRequestInfo')));
    expect(infos, 0);
  });

  testWidgets('requested details show in the call screen card', (
    tester,
  ) async {
    await pumpDesignFrame(
      tester,
      Scaffold(
        body: IncomingCallView(
          identity: _identity(isContact: false),
          onDecline: () {},
          onAnswer: () {},
          onRequestInfo: () {},
          sharedData: SharedData(
            (b) => b
              ..fullAge = 47
              ..state = 'Smíchov',
          ),
        ),
      ),
      frame: const Size(393, 852),
    );
    expect(find.byKey(const Key('CallerSharesCard')), findsOneWidget);
    expect(find.textContaining('47', findRichText: true), findsOneWidget);
    expect(
      find.textContaining('Smíchov', findRichText: true),
      findsOneWidget,
    );
    expect(find.byKey(const Key('IncomingCallRequestStatus')), findsNothing);
  });

  testWidgets('a timed-out request says so on the screen', (tester) async {
    await pumpDesignFrame(
      tester,
      Scaffold(
        body: IncomingCallView(
          identity: _identity(isContact: false),
          onDecline: () {},
          onAnswer: () {},
          onRequestInfo: () {},
          infoRequestStatus: InfoRequestStatus.timedOut,
        ),
      ),
      frame: const Size(393, 852),
    );
    expect(find.text('No response from the caller.'), findsOneWidget);
    final pill = tester.widget<BasicButton>(
      find.byKey(const Key('IncomingCallRequestInfo')),
    );
    expect(pill.onPressed, isNotNull);
    expect(pill.label, 'Request more info');
  });
}
