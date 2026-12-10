import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:api_client/api_client.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/utils/trustwork_api_service.dart';

/// The Extra IDs my pending incoming contact requests came through, keyed by
/// request id (Figma 1739:4774 "Via Extra ID: <label>").
///
/// Only the middleware knows them: the Matrix request card is posted as the
/// requester, who must never see my label, so it carries no Extra ID. The
/// map is refilled from `/contacts/requests/incoming` by [refresh] (app
/// start/resume, a new request card) and by every other fetch of that list
/// via [ticket] + [absorb].
class ExtraIdStamps extends ValueNotifier<Map<int, ExtraIdStamp>> {
  ExtraIdStamps({Future<Iterable<IncomingContactRequest>> Function()? load})
    : _load = load,
      super(const {});

  static final instance = ExtraIdStamps();

  final Future<Iterable<IncomingContactRequest>> Function()? _load;
  Future<Iterable<IncomingContactRequest>?>? _inFlight;
  bool _again = false;
  int _issued = 0;
  int _applied = 0;

  /// The Extra ID request [requestId] came through, or null.
  ExtraIdStamp? operator [](int? requestId) =>
      requestId == null ? null : value[requestId];

  /// Take one right before fetching the incoming list and pass it to
  /// [absorb], so a fetch that started earlier can't overwrite the result
  /// of one that started later.
  int ticket() => ++_issued;

  /// Replaces the map with the stamps of [requests] (the whole incoming
  /// list), unless a fetch started after [ticket] was applied already.
  /// Returns whether it was applied.
  bool absorb(Iterable<IncomingContactRequest> requests, {int? ticket}) {
    if (ticket != null) {
      if (ticket < _applied) return false;
      _applied = ticket;
    }
    final next = {for (final r in requests) r.id: ?r.extraId};
    if (!mapEquals(next, value)) value = next;
    return true;
  }

  /// Refetches the incoming requests and returns them (null when the fetch
  /// failed). One fetch at a time: calls made while one is running share
  /// it and trigger exactly one more fetch after it, so a burst of new
  /// request cards costs two requests, and the newest list always wins.
  Future<Iterable<IncomingContactRequest>?> refresh() {
    if (_inFlight case final running?) {
      _again = true;
      return running;
    }
    return _inFlight = _run().whenComplete(() => _inFlight = null);
  }

  Future<Iterable<IncomingContactRequest>?> _run() async {
    Iterable<IncomingContactRequest>? latest;
    final load =
        _load ?? TrustworkApiService.instance.getIncomingContactRequests;
    do {
      _again = false;
      final ticket = this.ticket();
      try {
        final requests = await load();
        if (absorb(requests, ticket: ticket)) latest = requests;
      } catch (e) {
        Logs().w('[EXTRA-ID] incoming requests refresh failed', e);
      }
    } while (_again);
    return latest;
  }

  /// Forgets everything, e.g. on logout; a fetch still in flight from
  /// before is ignored.
  void clear() {
    _applied = ++_issued;
    value = const {};
  }
}
