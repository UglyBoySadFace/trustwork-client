import 'dart:async';

import 'package:api_client/api_client.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/pages/dialer/view_model/info_request_view_model.dart';
import 'package:fluffychat/utils/data_sharing/data_sharing_service.dart';
import 'package:fluffychat/utils/data_sharing/shareable_field.dart';

void main() {
  late Completer<DataSharingOutcome> reply;
  late List<Set<ShareableField>> sent;
  late List<Set<ShareableField>> declined;
  late InfoRequestViewModel vm;

  setUp(() {
    sent = [];
    declined = [];
    reply = Completer();
    vm = InfoRequestViewModel(
      request: (fields) {
        sent.add(fields);
        return reply.future;
      },
      onDeclined: declined.add,
    );
  });

  tearDown(() => vm.dispose());

  test('approved details are kept for the call screen', () async {
    final done = vm.send({ShareableField.fullAge});
    expect(vm.value.status, InfoRequestStatus.waiting);
    reply.complete(DataSharingApproved(SharedData((b) => b..fullAge = 47)));
    await done;
    expect(vm.value.status, InfoRequestStatus.idle);
    expect(vm.value.data?.fullAge, 47);
  });

  test('a second request adds to the first one', () async {
    final first = vm.send({ShareableField.fullAge});
    reply.complete(DataSharingApproved(SharedData((b) => b..fullAge = 47)));
    await first;
    reply = Completer();
    final second = vm.send({ShareableField.state});
    reply.complete(DataSharingApproved(SharedData((b) => b..state = 'Praha')));
    await second;
    expect(vm.value.data?.fullAge, 47);
    expect(vm.value.data?.state, 'Praha');
  });

  test('approved with no values says nothing was shared', () async {
    final done = vm.send({ShareableField.streetFull});
    reply.complete(DataSharingApproved(SharedData()));
    await done;
    expect(vm.value.status, InfoRequestStatus.nothingShared);
  });

  test('no second request while waiting', () async {
    unawaited(vm.send({ShareableField.fullAge}));
    unawaited(vm.send({ShareableField.state}));
    expect(sent, [
      {ShareableField.fullAge},
    ]);
  });

  test('timeout and error show on the screen', () async {
    final done = vm.send({ShareableField.fullAge});
    reply.complete(DataSharingTimedOut());
    await done;
    expect(vm.value.status, InfoRequestStatus.timedOut);

    reply = Completer();
    final again = vm.send({ShareableField.fullAge});
    reply.complete(DataSharingErrored('boom'));
    await again;
    expect(vm.value.status, InfoRequestStatus.errored);
  });

  test('decline reports the fields', () async {
    final done = vm.send({ShareableField.streetFull});
    reply.complete(DataSharingDeclined());
    await done;
    expect(declined, [
      {ShareableField.streetFull},
    ]);
    expect(vm.value.status, InfoRequestStatus.idle);
  });

  test('close drops waiting; a late timeout stays hidden, late data shows', () async {
    final done = vm.send({ShareableField.fullAge});
    vm.close();
    expect(vm.value.status, InfoRequestStatus.idle);
    reply.complete(DataSharingTimedOut());
    await done;
    expect(vm.value.status, InfoRequestStatus.idle);

    reply = Completer();
    final lateReply = vm.send({ShareableField.fullAge});
    vm.close();
    reply.complete(DataSharingApproved(SharedData((b) => b..fullAge = 47)));
    await lateReply;
    expect(vm.value.status, InfoRequestStatus.idle);
    expect(vm.value.data?.fullAge, 47);
  });

  test('merge lays the requested fields over the proactive ones', () {
    final merged = ShareableField.merge(
      SharedData(
        (b) => b
          ..country = 'CZ'
          ..fullAge = 40,
      ),
      SharedData((b) => b..fullAge = 47),
    );
    expect(merged?.country, 'CZ');
    expect(merged?.fullAge, 47);
    expect(ShareableField.merge(null, null), isNull);
  });
}
