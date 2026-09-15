import 'dart:async';

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/pages/dialer/data_sharing_request_sheet.dart';
import 'package:fluffychat/utils/data_sharing/data_sharing_service.dart';
import 'package:fluffychat/utils/data_sharing/shareable_field.dart';
import '../../design_goldens/golden_harness.dart';

/// Requester side of an incoming call-to-connect call: the other side
/// declines the info request.
void main() {
  const ownId = '@me:trustwork.onmatrix.chat';
  const callerId = '@u420776836170:trustwork.onmatrix.chat';

  testWidgets('decline reports the fields, closes the sheet, no snackbar', (
    tester,
  ) async {
    final incoming = StreamController<ToDeviceEvent>.broadcast();
    final requestIds = <String>[];
    final service = DataSharingService.forTesting(
      toDeviceEvents: incoming.stream,
      ownUserId: ownId,
      sendOverride: (_, _, message) async =>
          requestIds.add(message['request_id'] as String),
    );
    final declined = <Set<ShareableField>>[];

    await pumpDesignFrame(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              builder: (_) => DataSharingRequestSheet(
                callerDisplayName: '420 776 836 170',
                callerMatrixId: callerId,
                service: service,
                onDeclined: declined.add,
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
      frame: const Size(393, 852),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Full address'));
    await tester.pump();
    await tester.tap(find.text('Send request'));
    await tester.pump();
    await tester.pump();
    expect(requestIds, hasLength(1));

    incoming.add(
      ToDeviceEvent(
        sender: callerId,
        type: DataSharingService.eventTypeDecline,
        content: {'request_id': requestIds.single},
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();

    expect(declined, [
      {ShareableField.streetFull},
    ]);
    expect(find.byType(DataSharingRequestSheet), findsNothing);
    expect(find.byType(SnackBar), findsNothing);

    service.dispose();
    await incoming.close();
  });
}
