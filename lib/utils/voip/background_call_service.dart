import 'package:flutter/widgets.dart';

import 'package:matrix/matrix.dart';

import 'package:fluffychat/utils/platform_infos.dart';

/// Whether the sync loop should run: while the app is in front, and in the
/// background only during a call, because nothing but the invite is pushed.
///
/// `hidden` is a step on the way to or from `paused`, and `detached` is the
/// mode for handling pushes without a GUI, so both are background.
bool syncWanted(AppLifecycleState? state, {required bool callActive}) =>
    callActive || state == null || state == AppLifecycleState.resumed;

/// The calls of the running app, as far as [BackgroundCallService] needs them.
abstract interface class InAppCalls {
  /// The call that is ringing, being placed or running.
  String? get currentCallId;
}

/// Keeps the sync loop alive in the background while there is a call.
class BackgroundCallService {
  BackgroundCallService._();

  static BackgroundCallService instance = BackgroundCallService._();

  @visibleForTesting
  static void reset({bool? supported}) {
    _supportedInTests = supported;
    instance = BackgroundCallService._();
  }

  static bool? _supportedInTests;

  static bool get isSupported => _supportedInTests ?? PlatformInfos.isMobile;

  Client? _client;
  InAppCalls? _inApp;

  void attach(Client client, InAppCalls inApp) {
    if (!isSupported) return;
    _client = client;
    _inApp = inApp;
  }

  void detach(InAppCalls inApp) {
    if (identical(_inApp, inApp)) _inApp = null;
  }

  bool get hasActiveCall => _inApp?.currentCallId != null;

  /// Whether [client] must keep syncing in the background.
  bool needsSync(Client client) => identical(client, _client) && hasActiveCall;

  /// Starts or stops the sync loop for the current lifecycle and calls.
  void refreshSync() {
    final client = _client;
    if (!isSupported || client == null) return;
    client.backgroundSync = syncWanted(
      WidgetsBinding.instance.lifecycleState,
      callActive: hasActiveCall,
    );
  }
}
