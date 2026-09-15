import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:fluffychat/utils/call_history/call_history_service.dart';

/// One Calls-tab row: a peer's latest call plus its unseen missed calls.
@immutable
class CallsRow {
  final CallHistoryEntry latest;
  final int missedCount;

  const CallsRow({required this.latest, this.missedCount = 0});

  String get roomId => latest.roomId;
}

@immutable
class CallsState {
  final bool loading;

  /// One row per room, latest call first.
  final List<CallsRow> rows;

  const CallsState({this.loading = true, this.rows = const []});
}

/// Calls tab. Missed counts are taken against each room's last-seen time as
/// it was when the tab opened; opening the tab then marks every room seen, and
/// opening a contact ([openRoom]) clears that row's count.
class CallsViewModel extends ValueNotifier<CallsState> {
  final CallHistoryService service;
  final CallsLastSeenStore lastSeenStore;

  final Map<String, DateTime?> _lastSeenAtOpen = {};
  final Set<String> _cleared = {};
  StreamSubscription<List<CallHistoryEntry>>? _sub;
  late final DateTime _openedAt;

  CallsViewModel(this.service, this.lastSeenStore) : super(const CallsState()) {
    _openedAt = DateTime.now();
    _sub = service.watch().listen(_onEntries);
    unawaited(service.start());
  }

  void _onEntries(List<CallHistoryEntry> entries) {
    final latestByRoom = <String, CallHistoryEntry>{};
    for (final entry in entries) {
      final known = latestByRoom[entry.roomId];
      if (known == null || entry.startedAt.isAfter(known.startedAt)) {
        latestByRoom[entry.roomId] = entry;
      }
    }
    final rows =
        latestByRoom.values
            .map(
              (latest) => CallsRow(
                latest: latest,
                missedCount: _cleared.contains(latest.roomId)
                    ? 0
                    : service.missedSince(latest.roomId, _lastSeenFor(latest)),
              ),
            )
            .toList()
          ..sort((a, b) => b.latest.startedAt.compareTo(a.latest.startedAt));
    value = CallsState(loading: !service.loaded, rows: rows);
  }

  DateTime? _lastSeenFor(CallHistoryEntry entry) {
    final roomId = entry.roomId;
    if (!_lastSeenAtOpen.containsKey(roomId)) {
      _lastSeenAtOpen[roomId] = lastSeenStore.lastSeen(roomId);
      // Seen from now on: the next tab open starts counting afresh.
      unawaited(lastSeenStore.markSeen(roomId, _openedAt));
    }
    return _lastSeenAtOpen[roomId];
  }

  /// Marks [roomId] seen and clears its count; the page then navigates.
  void openRoom(String roomId) {
    _cleared.add(roomId);
    unawaited(lastSeenStore.markSeen(roomId));
    _onEntries(service.entries);
  }

  @override
  void dispose() {
    unawaited(_sub?.cancel());
    super.dispose();
  }
}
