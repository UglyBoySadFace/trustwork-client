import 'package:flutter_test/flutter_test.dart';
import 'package:record/record.dart';

/// A microphone-less [AudioRecorder] that logs the calls the voice-recording
/// view model makes, for widget tests and goldens.
class FakeAudioRecorder extends Fake implements AudioRecorder {
  /// The recorder calls in order: `pause`, `resume`, `stop`.
  final List<String> calls = [];

  /// What [stop] returns: the recording's path.
  String? path = '/tmp/recording.m4a';

  @override
  Future<void> pause() async => calls.add('pause');

  @override
  Future<void> resume() async => calls.add('resume');

  @override
  Future<String?> stop() async {
    calls.add('stop');
    return path;
  }

  @override
  Future<Amplitude> getAmplitude() async => Amplitude(current: -30, max: -10);
}

/// Thirty amplitude samples (3s at the view model's 100ms tick) in the
/// 1..100 range the view model stores, in the rhythm of the frames' waveform.
List<double> fakeAmplitudes() {
  const pattern = [22.0, 45.0, 100.0, 67.0, 45.0, 89.0, 22.0, 33.0, 78.0, 45.0];
  return [for (var i = 0; i < 30; i++) pattern[i % pattern.length]];
}
