// ignore_for_file: depend_on_referenced_packages

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:webrtc_interface/webrtc_interface.dart';

/// Just enough of WebRTC for the SDK to let a call ring and to answer it.
class FakePeerConnection extends RTCPeerConnection {
  final candidates = <RTCIceCandidate>[];

  bool _answers = false;
  bool _disposed = false;

  @override
  Future<void> setRemoteDescription(RTCSessionDescription description) async =>
      _answers = description.type == 'offer';

  @override
  Future<void> setLocalDescription(RTCSessionDescription description) async {}

  @override
  RTCIceGatheringState? get iceGatheringState => null;

  @override
  Future<RTCSessionDescription> createOffer([
    Map<String, dynamic> constraints = const {},
  ]) async => RTCSessionDescription('v=0', 'offer');

  @override
  Future<RTCSessionDescription> createAnswer([
    Map<String, dynamic> constraints = const {},
  ]) async => RTCSessionDescription('v=0', 'answer');

  @override
  Future<void> addCandidate(RTCIceCandidate candidate) async =>
      candidates.add(candidate);

  @override
  Future<RTCRtpSender> addTrack(
    MediaStreamTrack track, [
    MediaStream? stream,
  ]) async {
    // What flutter_webrtc does on Android.
    if (_disposed) throw 'peerConnection is null';
    // The first track of a call we place makes the SDK create its offer.
    if (!_answers) unawaited(Future(() => onRenegotiationNeeded?.call()));
    return _FakeSender();
  }

  @override
  Future<void> close() async {}

  @override
  Future<void> dispose() async => _disposed = true;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

class FakeMediaDevices extends MediaDevices {
  /// Set to keep the microphone prompt open.
  Completer<void>? prompt;

  @override
  Future<MediaStream> getUserMedia(Map<String, dynamic> constraints) async {
    await prompt?.future;
    return _FakeStream();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

class _FakeSender extends Fake implements RTCRtpSender {}

class _FakeStream extends MediaStream {
  _FakeStream() : super('stream', 'local');

  final _tracks = [_FakeTrack()];

  @override
  List<MediaStreamTrack> getTracks() => _tracks;

  @override
  List<MediaStreamTrack> getAudioTracks() => _tracks;

  @override
  List<MediaStreamTrack> getVideoTracks() => [];

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

class _FakeTrack extends MediaStreamTrack {
  @override
  bool enabled = true;

  @override
  String get id => 'track';

  @override
  String get kind => 'audio';

  @override
  void enableSpeakerphone(bool enable) {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}
