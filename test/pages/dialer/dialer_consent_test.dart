import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/pages/dialer/view_model/call_consent_view_model.dart';
import 'package:fluffychat/utils/data_sharing/data_sharing_service.dart';
import 'package:fluffychat/utils/data_sharing/shareable_field.dart';

/// Caller-side consent flow of the dialer (`MyCallingPage` delegates the
/// queue, the ringing-window gate, approve and decline-then-hang-up to
/// [CallConsentViewModel]).
void main() {
  IncomingDataRequest request(String id, Set<ShareableField> fields) =>
      IncomingDataRequest(
        requestId: id,
        fromMatrixId: '@u420608013041:trustwork.onmatrix.chat',
        fields: fields,
      );

  final addressAndAge = request('r1', {
    ShareableField.streetFull,
    ShareableField.isAdult,
  });

  CallConsentViewModel build({
    List<String>? log,
    ConsentApproveFn? approve,
    ConsentDeclineFn? decline,
    Map<ShareableField, bool> prefs = const {},
    Duration timeout = const Duration(seconds: 2),
  }) => CallConsentViewModel(
    approve: approve ?? (_, _) async => log?.add('approve'),
    decline: decline ?? (_) async => log?.add('decline'),
    hangUp: () => log?.add('hangUp'),
    readPreferences: () => prefs,
    declineSendTimeout: timeout,
  );

  test('decline sends the event, then rejects the call', () async {
    final log = <String>[];
    final sent = Completer<void>();
    final service = DataSharingService.forTesting(
      toDeviceEvents: const Stream.empty(),
      ownUserId: '@me:trustwork.onmatrix.chat',
      sendOverride: (matrixId, type, message) async {
        log.add('send $type ${message['request_id']}');
        sent.complete();
      },
    );
    addTearDown(service.dispose);
    final vm = build(log: log, decline: service.decline);
    vm.enqueue(addressAndAge);
    vm.enqueue(request('r2', {ShareableField.country}));

    await vm.decline(addressAndAge);

    expect(log, ['send m.data_decline r1', 'hangUp']);
    expect(vm.value, isNull);
    expect(vm.queuedCount, 0);
  });

  test('decline hangs up anyway when the send times out', () async {
    final log = <String>[];
    final vm = build(
      log: log,
      decline: (_) => Completer<void>().future,
      timeout: const Duration(milliseconds: 20),
    );
    vm.enqueue(addressAndAge);
    await vm.decline(addressAndAge);
    expect(log, ['hangUp']);
    expect(vm.value, isNull);
  });

  test('decline hangs up when the send fails', () async {
    final log = <String>[];
    final vm = build(log: log, decline: (_) async => throw StateError('x'));
    vm.enqueue(addressAndAge);
    await vm.decline(addressAndAge);
    expect(log, ['hangUp']);
  });

  test('approve sends only the selected fields and keeps ringing', () async {
    final log = <String>[];
    Set<ShareableField>? approved;
    final vm = build(
      log: log,
      approve: (req, fields) async => approved = fields,
    );
    vm.enqueue(addressAndAge);
    expect(await vm.approve(addressAndAge, {ShareableField.streetFull}), true);
    expect(approved, {ShareableField.streetFull});
    expect(log, isEmpty); // no hang-up
    expect(vm.value, isNull);
  });

  test('a failed approve keeps the prompt for a retry', () async {
    final vm = build(approve: (_, _) async => throw StateError('500'));
    vm.enqueue(addressAndAge);
    expect(await vm.approve(addressAndAge, {ShareableField.isAdult}), false);
    expect(vm.value?.request, same(addressAndAge));
  });

  test('queue shows the next request after the current one resolves', () async {
    final second = request('r2', {ShareableField.country});
    final vm = build(prefs: {ShareableField.country: true});
    vm.enqueue(addressAndAge);
    vm.enqueue(second);
    expect(vm.value?.request, same(addressAndAge));
    expect(vm.queuedCount, 1);

    await vm.approve(addressAndAge, {ShareableField.isAdult});

    expect(vm.value?.request, same(second));
    expect(vm.value?.defaults, {ShareableField.country: true});
  });

  test('initial switch values come from the sharing preferences', () {
    final vm = build(prefs: {ShareableField.streetFull: true});
    vm.enqueue(addressAndAge);
    expect(vm.value?.defaults, {
      ShareableField.streetFull: true,
      ShareableField.isAdult: false,
    });
  });

  test('the card disappears when the call leaves ringing', () {
    final vm = build();
    vm.enqueue(addressAndAge);
    vm.enqueue(request('r2', {ShareableField.country}));

    vm.onCallState(CallState.kInviteSent);
    vm.onCallState(CallState.kRinging);
    expect(vm.value, isNotNull);

    vm.onCallState(CallState.kConnecting);
    expect(vm.value, isNull);
    expect(vm.queuedCount, 0);
  });

  test('a late approve after the window closed does not resurface', () async {
    final done = Completer<void>();
    final vm = build(approve: (_, _) => done.future);
    vm.enqueue(addressAndAge);
    final pending = vm.approve(addressAndAge, {ShareableField.isAdult});
    vm.onCallState(CallState.kEnded);
    vm.enqueue(request('r2', {ShareableField.country}));
    vm.close();
    done.complete();
    await pending;
    expect(vm.value, isNull);
  });

  test('ringing window', () {
    for (final s in [
      null,
      CallState.kFledgling,
      CallState.kWaitLocalMedia,
      CallState.kCreateOffer,
      CallState.kInviteSent,
      CallState.kRinging,
    ]) {
      expect(CallConsentViewModel.inDataSharingWindow(s), isTrue, reason: '$s');
    }
    for (final s in [
      CallState.kCreateAnswer,
      CallState.kConnecting,
      CallState.kConnected,
      CallState.kEnding,
      CallState.kEnded,
    ]) {
      expect(
        CallConsentViewModel.inDataSharingWindow(s),
        isFalse,
        reason: '$s',
      );
    }
  });
}
