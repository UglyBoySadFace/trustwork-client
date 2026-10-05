import 'dart:async';

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/pages/chat/recording_input_row.dart';
import 'package:fluffychat/pages/chat/recording_view_model.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import '../../utils/fake_audio_recorder.dart';
import '../../widgets/trustwork/trustwork_test_app.dart';

class _Sent {
  final String path;
  final int durationMs;
  final List<int> waveform;

  _Sent(this.path, this.durationMs, this.waveform);
}

/// The voice-recording row (CHAT_verified-4 and -5) with a fake recorder: its
/// controls call the view model, and the view model swaps the recording and
/// paused layouts.
void main() {
  late FakeAudioRecorder recorder;
  late List<_Sent> sent;
  Completer<void>? sendGate;

  RecordingViewModelState viewModel(WidgetTester tester) =>
      tester.state<RecordingViewModelState>(find.byType(RecordingViewModel));

  Future<void> pumpRow(
    WidgetTester tester, {
    Brightness brightness = Brightness.dark,
    bool paused = false,
  }) async {
    await pumpComponent(
      tester,
      RecordingViewModel(
        builder: (context, state) => RecordingInputRow(
          state: state,
          onSend: (path, duration, waveform, fileName) async {
            sent.add(_Sent(path, duration, waveform));
            await sendGate?.future;
          },
        ),
      ),
      brightness: brightness,
    );
    viewModel(tester).debugBeginRecording(
      recorder,
      duration: const Duration(seconds: 3),
      amplitudes: fakeAmplitudes(),
      paused: paused,
    );
    await tester.pump();
  }

  /// Replacing the row disposes the view model, stopping its timer.
  Future<void> dispose(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    sendGate = null;
  }

  setUp(() {
    recorder = FakeAudioRecorder();
    sent = [];
    sendGate = null;
  });

  test('formats the duration as m:ss', () {
    String f(int s) => RecordingInputRow.formatDuration(Duration(seconds: s));
    expect(f(0), '0:00');
    expect(f(3), '0:03');
    expect(f(65), '1:05');
    expect(f(600), '10:00');
  });

  testWidgets('recording: timer, delete, red pause ring and send', (
    tester,
  ) async {
    await pumpRow(tester);
    final tokens = TrustworkTokens.of(
      tester.element(find.byType(RecordingInputRow)),
    );

    expect(find.text('0:03'), findsOneWidget);
    expect(find.byTooltip('Cancel'), findsOneWidget);
    expect(find.byTooltip('Pause'), findsOneWidget);
    expect(find.byTooltip('Send audio'), findsOneWidget);
    expect(find.byTooltip('Resume'), findsNothing);
    expect(find.byKey(RecordingInputRow.pillKey), findsNothing);

    final icons = tester.widgetList<TwIcon>(find.byType(TwIcon)).toList();
    expect(
      icons.map((w) => w.icon),
      containsAll([TwIcons.bin, TwIcons.pauseCircle, TwIcons.sendArrow]),
    );
    expect(
      icons.firstWhere((w) => w.icon == TwIcons.pauseCircle).color,
      tokens.red,
    );
    expect(tokens.red, const Color(0xFFED0000));
    expect(
      icons.firstWhere((w) => w.icon == TwIcons.bin).color,
      tokens.neutralDark2,
    );

    await dispose(tester);
  });

  testWidgets('pause calls the recorder and shows the paused pill', (
    tester,
  ) async {
    await pumpRow(tester);

    await tester.tap(find.byTooltip('Pause'));
    await tester.pump();

    expect(recorder.calls, ['pause']);
    expect(viewModel(tester).isPaused, isTrue);
    expect(find.byKey(RecordingInputRow.pillKey), findsOneWidget);
    expect(find.text('0:03'), findsOneWidget);
    expect(find.byTooltip('Resume'), findsOneWidget);
    expect(find.byTooltip('Pause'), findsNothing);
    final icons = tester.widgetList<TwIcon>(find.byType(TwIcon)).toList();
    expect(icons.map((w) => w.icon), contains(TwIcons.microphone));
    expect(icons.map((w) => w.icon), isNot(contains(TwIcons.pauseCircle)));
    // Paused: the duration stops.
    await tester.pump(const Duration(milliseconds: 500));
    expect(viewModel(tester).duration, const Duration(seconds: 3));

    await dispose(tester);
  });

  testWidgets('resume calls the recorder and goes back to recording', (
    tester,
  ) async {
    await pumpRow(tester, paused: true);
    expect(find.byKey(RecordingInputRow.pillKey), findsOneWidget);

    await tester.tap(find.byTooltip('Resume'));
    await tester.pump();

    expect(recorder.calls, ['resume']);
    expect(viewModel(tester).isPaused, isFalse);
    expect(find.byKey(RecordingInputRow.pillKey), findsNothing);
    expect(find.byTooltip('Pause'), findsOneWidget);
    // Recording again: the timer ticks and the amplitude is sampled.
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      viewModel(tester).duration,
      greaterThan(const Duration(seconds: 3)),
    );
    expect(find.text('0:03'), findsOneWidget);

    await dispose(tester);
  });

  testWidgets('delete stops the recorder and drops the recording', (
    tester,
  ) async {
    await pumpRow(tester);

    await tester.tap(find.byTooltip('Cancel'));
    await tester.pump();

    expect(recorder.calls, ['stop']);
    expect(viewModel(tester).isRecording, isFalse);
    expect(viewModel(tester).duration, Duration.zero);
    expect(viewModel(tester).amplitudeTimeline, isEmpty);
    expect(sent, isEmpty);

    await dispose(tester);
  });

  testWidgets('send stops the recorder and hands the recording over', (
    tester,
  ) async {
    await pumpRow(tester);

    await tester.tap(find.byTooltip('Send audio'));
    await tester.pump();
    await tester.pump();

    expect(sent, hasLength(1));
    expect(sent.single.path, '/tmp/recording.m4a');
    expect(sent.single.durationMs, 3000);
    expect(sent.single.waveform, hasLength(30));
    // Sent: the recording is done.
    expect(recorder.calls, contains('stop'));
    expect(viewModel(tester).isRecording, isFalse);

    await dispose(tester);
  });

  testWidgets('send from the paused pill sends once and ignores a second tap', (
    tester,
  ) async {
    await pumpRow(tester, paused: true);
    sendGate = Completer<void>();

    await tester.tap(find.byTooltip('Send audio'));
    await tester.pump();
    await tester.pump();

    // In flight: a spinner replaces the arrow and the button is disabled.
    expect(viewModel(tester).isSending, isTrue);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(
      tester.widgetList<TwIcon>(find.byType(TwIcon)).map((w) => w.icon),
      isNot(contains(TwIcons.sendArrow)),
    );
    await tester.tap(find.byTooltip('Send audio'), warnIfMissed: false);
    await tester.pump();
    expect(sent, hasLength(1));

    sendGate!.complete();
    await tester.pump();
    await tester.pump();
    expect(viewModel(tester).isRecording, isFalse);

    await dispose(tester);
  });

  for (final brightness in componentBrightnesses) {
    testWidgets('renders both states without errors ($brightness)', (
      tester,
    ) async {
      await pumpRow(tester, brightness: brightness);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Pause'));
      await tester.pump();
      expect(tester.takeException(), isNull);
      await dispose(tester);
    });
  }
}
