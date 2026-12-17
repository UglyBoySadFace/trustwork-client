import 'package:flutter/services.dart';

import 'package:flutter_callkit_incoming/entities/entities.dart';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';

import 'package:fluffychat/utils/platform_infos.dart';

/// Shows, ends and lists calls on the system incoming-call UI.
///
/// Use these instead of the methods of [FlutterCallkitIncoming]: on Android
/// the plugin loses its context when the activity is destroyed, although our
/// engine keeps running. Showing a call then silently does nothing, and ending
/// or listing calls throws. MainActivity.kt implements them without an
/// activity.
abstract class CallkitChannel {
  static const _channel = MethodChannel('chat.fluffy.fluffychat/callkit');

  static Future<void> show(CallKitParams params) => PlatformInfos.isAndroid
      ? _channel.invokeMethod<void>('show', params.toJson())
      : FlutterCallkitIncoming.showCallkitIncoming(params);

  static Future<void> end(String callId) => PlatformInfos.isAndroid
      ? _channel.invokeMethod<void>('end', callId)
      : FlutterCallkitIncoming.endCall(callId);

  static Future<Object?> activeCalls() => PlatformInfos.isAndroid
      ? _channel.invokeMethod<Object?>('activeCalls')
      : FlutterCallkitIncoming.activeCalls();
}
