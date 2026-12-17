// ignore_for_file: implementation_imports
import 'package:matrix/matrix.dart';
import 'package:matrix/src/voip/models/call_options.dart';
import 'package:matrix/src/voip/models/voip_id.dart';

import 'package:fluffychat/utils/voip_plugin.dart';

/// Records the calls placed instead of setting up WebRTC. With [failure] it
/// throws the way the SDK does: after `currentCID` and `calls` were filled.
class FakeVoip implements VoIP {
  FakeVoip(this.client);

  @override
  final Client client;
  @override
  final Map<VoipId, CallSession> calls = {};
  @override
  VoipId? currentCID;

  Object? failure;
  final invites = <({String roomId, CallType type, String? userId})>[];

  @override
  Future<CallSession> inviteToCall(
    Room room,
    CallType type, {
    String? userId,
    String? deviceId,
  }) async {
    invites.add((roomId: room.id, type: type, userId: userId));
    final call = CallSession(
      CallOptions(
        callId: 'call${invites.length}',
        type: type,
        dir: CallDirection.kOutgoing,
        room: room,
        voip: this,
        localPartyId: 'party',
        iceServers: const [],
      ),
    );
    final id = VoipId(roomId: room.id, callId: call.callId);
    calls[id] = call;
    currentCID = id;
    if (failure case final failure?) throw failure;
    return call;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeVoipPlugin implements VoipPlugin {
  FakeVoipPlugin(this.voip);

  @override
  VoIP voip;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
