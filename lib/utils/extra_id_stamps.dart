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
/// map is refilled from `/contacts/requests/incoming` whenever the app
/// fetches that list anyway, and when a new request card arrives.
class ExtraIdStamps extends ValueNotifier<Map<int, ExtraIdStamp>> {
  ExtraIdStamps({Future<Iterable<IncomingContactRequest>> Function()? load})
    : _load = load,
      super(const {});

  static final instance = ExtraIdStamps();

  final Future<Iterable<IncomingContactRequest>> Function()? _load;
  Future<void>? _inFlight;

  /// The Extra ID request [requestId] came through, or null.
  ExtraIdStamp? operator [](int? requestId) =>
      requestId == null ? null : value[requestId];

  /// Replaces the map with the stamps of [requests] (the whole incoming list).
  void absorb(Iterable<IncomingContactRequest> requests) {
    final next = {for (final r in requests) r.id: ?r.extraId};
    if (!mapEquals(next, value)) value = next;
  }

  /// Refetches the incoming requests; concurrent calls share one fetch.
  Future<void> refresh() =>
      _inFlight ??= _refresh().whenComplete(() => _inFlight = null);

  Future<void> _refresh() async {
    try {
      final load =
          _load ?? TrustworkApiService.instance.getIncomingContactRequests;
      absorb(await load());
    } catch (e) {
      Logs().w('[EXTRA-ID] incoming requests refresh failed', e);
    }
  }

  /// Forgets everything, e.g. on logout.
  void clear() => value = const {};
}
