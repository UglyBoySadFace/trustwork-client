import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/pages/dialer/view_model/caller_identity_view_model.dart';
import 'package:fluffychat/pages/dialer/view_model/post_call_summary_view_model.dart';
import 'package:fluffychat/pages/dialer/widgets/declined_banner.dart';
import 'package:fluffychat/pages/dialer/widgets/post_call_summary.dart';
import 'package:fluffychat/utils/data_sharing/shareable_field.dart';
import '../../design_goldens/golden_harness.dart';

const _stranger = CallerIdentity(
  peerMxid: '@u420776836170:trustwork.onmatrix.chat',
  name: 'Jan Novák',
  trustworkId: '420 776 836 170',
  isContact: false,
  isOutgoing: false,
);

void main() {
  group('holdsOnEnd', () {
    test('declined and never connected holds the summary', () {
      expect(
        PostCallSummaryViewModel.holdsOnEnd(
          declinedFields: {ShareableField.streetFull},
          everConnected: false,
        ),
        isTrue,
      );
    });

    test('an end without a decline closes as before', () {
      expect(
        PostCallSummaryViewModel.holdsOnEnd(
          declinedFields: null,
          everConnected: false,
        ),
        isFalse,
      );
      expect(
        PostCallSummaryViewModel.holdsOnEnd(
          declinedFields: const {},
          everConnected: false,
        ),
        isFalse,
      );
    });

    test('a call that connected after a decline closes as before', () {
      expect(
        PostCallSummaryViewModel.holdsOnEnd(
          declinedFields: {ShareableField.streetFull},
          everConnected: true,
        ),
        isFalse,
      );
    });
  });

  group('view model', () {
    test('Done with Block blocks the request id, then closes', () async {
      final blocked = <int>[];
      var closed = 0;
      final vm = PostCallSummaryViewModel(
        isContact: false,
        loadRequestId: () async => 42,
        block: (id) async => blocked.add(id),
        onClose: () => closed++,
      );
      addTearDown(vm.dispose);
      await Future<void>.delayed(Duration.zero);
      expect(vm.value.canBlock, isTrue);

      vm.select(PostCallChoice.block);
      expect(await vm.done(), isTrue);
      expect(blocked, [42]);
      expect(closed, 1);
    });

    test('No action makes no API call and closes', () async {
      var blocks = 0;
      var closed = 0;
      final vm = PostCallSummaryViewModel(
        isContact: false,
        loadRequestId: () async => 42,
        block: (_) async => blocks++,
        onClose: () => closed++,
      );
      addTearDown(vm.dispose);
      await Future<void>.delayed(Duration.zero);

      expect(vm.value.choice, PostCallChoice.noAction);
      expect(await vm.done(), isTrue);
      expect(blocks, 0);
      expect(closed, 1);
    });

    test('a block failure keeps the summary open', () async {
      var closed = 0;
      final vm = PostCallSummaryViewModel(
        isContact: false,
        loadRequestId: () async => 42,
        block: (_) async => throw StateError('offline'),
        onClose: () => closed++,
      );
      addTearDown(vm.dispose);
      await Future<void>.delayed(Duration.zero);

      vm.select(PostCallChoice.block);
      expect(await vm.done(), isFalse);
      expect(closed, 0);
      expect(vm.value.busy, isFalse);
      expect(vm.value.error, isA<StateError>());
      expect(vm.value.choice, PostCallChoice.block);
    });

    test('contacts never load a request id and cannot block', () async {
      var loads = 0;
      var blocks = 0;
      final vm = PostCallSummaryViewModel(
        isContact: true,
        loadRequestId: () async {
          loads++;
          return 42;
        },
        block: (_) async => blocks++,
        onClose: () {},
      );
      addTearDown(vm.dispose);
      await Future<void>.delayed(Duration.zero);

      vm.select(PostCallChoice.block);
      expect(vm.value.canBlock, isFalse);
      expect(vm.value.choice, PostCallChoice.noAction);
      await vm.done();
      expect(loads, 0);
      expect(blocks, 0);
    });
  });

  group('PostCallSummary', () {
    Future<void> pumpSummary(
      WidgetTester tester,
      PostCallSummaryViewModel Function() create, {
      CallerIdentity identity = _stranger,
    }) => pumpDesignFrame(
      tester,
      Scaffold(
        body: PostCallSummary(
          identity: identity,
          declinedFields: const [ShareableField.streetFull],
          createViewModel: create,
        ),
      ),
      frame: const Size(393, 852),
    );

    testWidgets('stranger: banner, choices, Block + Done calls the API', (
      tester,
    ) async {
      final blocked = <int>[];
      var closed = 0;
      await pumpSummary(
        tester,
        () => PostCallSummaryViewModel(
          isContact: false,
          loadRequestId: () async => 7,
          block: (id) async => blocked.add(id),
          onClose: () => closed++,
        ),
      );
      expect(find.byType(DeclinedBanner), findsOneWidget);
      expect(find.byKey(const Key('CallerHeaderRejectedPill')), findsOneWidget);
      expect(find.text('Jan Novák'), findsOneWidget);

      await tester.tap(find.byKey(const Key('PostCall-block')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('PostCallDone')));
      // The Done spinner stays until the host removes the overlay.
      await tester.pump();
      await tester.pump();
      expect(blocked, [7]);
      expect(closed, 1);
    });

    testWidgets('block failure shows a snackbar and stays', (tester) async {
      var closed = 0;
      await pumpSummary(
        tester,
        () => PostCallSummaryViewModel(
          isContact: false,
          loadRequestId: () async => 7,
          block: (_) async => throw StateError('offline'),
          onClose: () => closed++,
        ),
      );
      await tester.tap(find.byKey(const Key('PostCall-block')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('PostCallDone')));
      await tester.pump();
      await tester.pump();
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.byType(DeclinedBanner), findsOneWidget);
      expect(closed, 0);
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });

    testWidgets('contact: Block is hidden, only Done', (tester) async {
      await pumpSummary(
        tester,
        () => PostCallSummaryViewModel(
          isContact: true,
          loadRequestId: () async => 7,
          block: (_) async {},
          onClose: () {},
        ),
        identity: _stranger.copyWith(isContact: true, name: 'Alice'),
      );
      expect(find.byKey(const Key('PostCall-block')), findsNothing);
      expect(find.byKey(const Key('PostCall-noAction')), findsNothing);
      expect(find.byKey(const Key('PostCallDone')), findsOneWidget);
    });
  });
}
