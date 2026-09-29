import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:matrix/matrix.dart';

import 'package:fluffychat/utils/data_sharing/data_sharing_service.dart';
import 'package:fluffychat/utils/data_sharing/shareable_field.dart';
import 'package:fluffychat/utils/data_sharing/sharing_levels.dart';

typedef ConsentApproveFn =
    Future<void> Function(
      IncomingDataRequest request,
      Set<ShareableField> fields,
    );
typedef ConsentDeclineFn = Future<void> Function(IncomingDataRequest request);

/// The request the consent card currently shows, with its initial switch
/// values from the sharing preferences.
@immutable
class CallConsentPrompt {
  final IncomingDataRequest request;
  final Map<ShareableField, bool> defaults;

  const CallConsentPrompt({required this.request, required this.defaults});
}

/// Caller-side data requests while an outgoing call rings: a FIFO queue, one
/// prompt at a time (`value`, null when nothing is shown).
///
/// - approve: `DataSharingService.approve` (`POST /data-sharing/approve`);
///   on failure the prompt stays so the user can retry.
/// - decline: sends the `m.data_decline` to-device event (awaited for at
///   most [declineSendTimeout]), then drops every prompt and hangs up.
/// - [onCallState] drops everything once the call leaves the pre-answer
///   window.
class CallConsentViewModel extends ValueNotifier<CallConsentPrompt?> {
  final ConsentApproveFn _approve;
  final ConsentDeclineFn _decline;
  final VoidCallback _hangUp;
  final Map<ShareableField, bool> Function() _readPreferences;
  final Duration declineSendTimeout;

  final List<IncomingDataRequest> _queue = [];
  bool _disposed = false;

  CallConsentViewModel({
    required ConsentApproveFn approve,
    required ConsentDeclineFn decline,
    required VoidCallback hangUp,
    required Map<ShareableField, bool> Function() readPreferences,
    this.declineSendTimeout = const Duration(seconds: 2),
  }) : _approve = approve,
       _decline = decline,
       _hangUp = hangUp,
       _readPreferences = readPreferences,
       super(null);

  /// True while the call is still in its pre-answer phase. Once the callee
  /// answers (kConnecting/kConnected) or the call ends, the data-sharing
  /// window is closed. The caller side moves through kInviteSent rather than
  /// kRinging, so both are accepted.
  static bool inDataSharingWindow(CallState? state) {
    switch (state) {
      case null:
      case CallState.kFledgling:
      case CallState.kWaitLocalMedia:
      case CallState.kCreateOffer:
      case CallState.kInviteSent:
      case CallState.kRinging:
        return true;
      case CallState.kCreateAnswer:
      case CallState.kConnecting:
      case CallState.kConnected:
      case CallState.kEnding:
      case CallState.kEnded:
        return false;
    }
  }

  /// Requests waiting behind the current prompt.
  int get queuedCount => _queue.length;

  void enqueue(IncomingDataRequest request) {
    if (_disposed) return;
    _queue.add(request);
    _showNext();
  }

  void _showNext() {
    if (_disposed || value != null || _queue.isEmpty) return;
    final next = _queue.removeAt(0);
    final prefs = _readPreferences();
    value = CallConsentPrompt(
      request: next,
      defaults: SharingLevels.consentDefaults(next.fields, prefs),
    );
  }

  void _resolve(IncomingDataRequest request) {
    if (_disposed || !identical(value?.request, request)) return;
    value = null;
    _showNext();
  }

  /// Returns false when the approve failed (the prompt stays).
  Future<bool> approve(
    IncomingDataRequest request,
    Set<ShareableField> fields,
  ) async {
    try {
      await _approve(request, fields);
    } catch (e, s) {
      Logs().w(
        '[DATA-SHARING] approve failed request_id=${request.requestId} matrix_id=${request.fromMatrixId}',
        e,
        s,
      );
      return false;
    }
    _resolve(request);
    return true;
  }

  /// Sends the decline, then ends the call.
  Future<void> decline(IncomingDataRequest request) async {
    try {
      await _decline(request).timeout(declineSendTimeout);
    } on TimeoutException {
      Logs().w(
        '[DATA-SHARING] decline send timed out; hanging up anyway request_id=${request.requestId}',
      );
    } catch (e, s) {
      Logs().w(
        '[DATA-SHARING] decline failed request_id=${request.requestId} matrix_id=${request.fromMatrixId}',
        e,
        s,
      );
    }
    close();
    _hangUp();
  }

  void onCallState(CallState state) {
    if (!inDataSharingWindow(state)) close();
  }

  /// Drops the current prompt and the queue.
  void close() {
    _queue.clear();
    if (!_disposed && value != null) value = null;
  }

  @override
  void dispose() {
    _disposed = true;
    _queue.clear();
    super.dispose();
  }
}
