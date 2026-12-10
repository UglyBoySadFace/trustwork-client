import 'package:flutter/foundation.dart';

import 'package:api_client/api_client.dart';

import 'package:fluffychat/utils/data_sharing/data_sharing_service.dart';
import 'package:fluffychat/utils/data_sharing/shareable_field.dart';

/// Where the callee's "Request more info" stands, shown on the call screen.
enum InfoRequestStatus {
  idle,
  waiting,
  timedOut,
  errored,

  /// The caller approved, but none of the asked-for fields had a value.
  nothingShared,
}

@immutable
class InfoRequestState {
  final InfoRequestStatus status;

  /// Everything the caller handed over on request during this call.
  final SharedData? data;

  const InfoRequestState({this.status = InfoRequestStatus.idle, this.data});

  bool get isWaiting => status == InfoRequestStatus.waiting;
}

/// Callee side of an incoming call: sends the info request and keeps the
/// result for the call screen, so the shared details show there instead of
/// in a sheet.
class InfoRequestViewModel extends ValueNotifier<InfoRequestState> {
  InfoRequestViewModel({required this.request, this.onDeclined})
    : super(const InfoRequestState());

  final Future<DataSharingOutcome> Function(Set<ShareableField> fields)
  request;

  /// The caller declined [fields]; they hang up next. Called even after
  /// [close], since the decline can land together with the hang-up.
  final ValueChanged<Set<ShareableField>>? onDeclined;

  /// Bumped per request and on [close]; an outcome for an older value only
  /// keeps its data, never its status.
  int _generation = 0;
  bool _disposed = false;

  Future<void> send(Set<ShareableField> fields) async {
    if (fields.isEmpty || value.isWaiting) return;
    final generation = ++_generation;
    value = InfoRequestState(
      status: InfoRequestStatus.waiting,
      data: value.data,
    );
    final outcome = await request(fields);
    if (_disposed) return;
    final current = generation == _generation;
    switch (outcome) {
      case DataSharingApproved(:final data):
        final got = fields.any((f) => f.isSharedIn(data));
        value = InfoRequestState(
          status: !current
              ? value.status
              : got
              ? InfoRequestStatus.idle
              : InfoRequestStatus.nothingShared,
          data: ShareableField.merge(value.data, data),
        );
      case DataSharingDeclined():
        if (current) _setStatus(InfoRequestStatus.idle);
        onDeclined?.call(fields);
      case DataSharingTimedOut():
        if (current) _setStatus(InfoRequestStatus.timedOut);
      case DataSharingErrored():
        if (current) _setStatus(InfoRequestStatus.errored);
    }
  }

  /// The call left the pre-answer window: drop the waiting state and any
  /// error. Details already received stay.
  void close() {
    _generation++;
    if (!_disposed) _setStatus(InfoRequestStatus.idle);
  }

  void _setStatus(InfoRequestStatus status) {
    if (value.status == status) return;
    value = InfoRequestState(status: status, data: value.data);
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
