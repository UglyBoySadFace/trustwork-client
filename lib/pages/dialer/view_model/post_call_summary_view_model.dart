import 'package:flutter/foundation.dart';

import 'package:matrix/matrix.dart';

import 'package:fluffychat/utils/data_sharing/shareable_field.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';

typedef ContactRequestIdLoader = Future<int?> Function();
typedef BlockContactRequestFn = Future<void> Function(int requestId);

enum PostCallChoice { noAction, block }

@immutable
class PostCallSummaryState {
  final PostCallChoice choice;

  /// The call-to-connect request id; null for contacts or when the room has
  /// no request stamp, which hides Block.
  final int? requestId;
  final bool busy;

  /// The last block failure, cleared on the next attempt.
  final Object? error;

  const PostCallSummaryState({
    this.choice = PostCallChoice.noAction,
    this.requestId,
    this.busy = false,
    this.error,
  });

  bool get canBlock => requestId != null;

  PostCallSummaryState copyWith({
    PostCallChoice? choice,
    int? requestId,
    bool? busy,
    Object? error,
    bool clearError = false,
  }) => PostCallSummaryState(
    choice: choice ?? this.choice,
    requestId: requestId ?? this.requestId,
    busy: busy ?? this.busy,
    error: clearError ? null : error ?? this.error,
  );
}

/// Post-call summary after the other side declined an info request and the
/// call ended: "No action" (default, no API call) or "Block from calling
/// you" (`blockContactRequest`, asymmetric: nothing is sent to the other
/// party), then Done closes the call screen.
class PostCallSummaryViewModel extends ValueNotifier<PostCallSummaryState> {
  final BlockContactRequestFn _block;
  final VoidCallback _onClose;
  bool _disposed = false;

  PostCallSummaryViewModel({
    required bool isContact,
    required VoidCallback onClose,
    ContactRequestIdLoader? loadRequestId,
    BlockContactRequestFn? block,
  }) : _block = block ?? TrustworkApiService.instance.blockContactRequest,
       _onClose = onClose,
       super(const PostCallSummaryState()) {
    if (!isContact && loadRequestId != null) _loadRequestId(loadRequestId);
  }

  /// Whether the ended call stays on the summary: only after a decline of
  /// a request made before the call ever connected. Every other end closes
  /// as before.
  static bool holdsOnEnd({
    required Set<ShareableField>? declinedFields,
    required bool everConnected,
  }) => declinedFields != null && declinedFields.isNotEmpty && !everConnected;

  Future<void> _loadRequestId(ContactRequestIdLoader load) async {
    int? id;
    try {
      id = await load();
    } catch (e, s) {
      Logs().w('[VOIP] post-call request id lookup failed', e, s);
    }
    if (_disposed || id == null) return;
    value = value.copyWith(requestId: id);
  }

  void select(PostCallChoice choice) {
    if (value.busy) return;
    if (choice == PostCallChoice.block && !value.canBlock) return;
    value = value.copyWith(choice: choice);
  }

  /// Blocks if chosen, then closes. Returns false (and keeps the summary)
  /// when the block fails.
  Future<bool> done() async {
    if (value.busy) return false;
    final requestId = value.requestId;
    if (value.choice == PostCallChoice.block && requestId != null) {
      value = value.copyWith(busy: true, clearError: true);
      try {
        await _block(requestId);
      } catch (e, s) {
        Logs().w('[VOIP] blockContactRequest($requestId) failed', e, s);
        if (!_disposed) value = value.copyWith(busy: false, error: e);
        return false;
      }
    }
    if (!_disposed) _onClose();
    return true;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
