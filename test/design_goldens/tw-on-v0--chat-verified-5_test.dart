// ignore_for_file: file_names

import 'package:flutter/widgets.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/pages/chat/recording_input_row.dart';
import 'package:fluffychat/pages/chat/recording_view_model.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import '../utils/fake_audio_recorder.dart';
import 'chat_verified_goldens.dart';

/// CHAT_verified-5 (456:2922): the recording paused. The timer and live
/// waveform give way to a pill like the composer field holding the waveform
/// and the duration ("0:03", 9px); under it delete, a red microphone that
/// resumes, and send.
///
/// Expected differences from the design PNG:
/// - no play button and no green playhead dot: the recorder has no
///   playback, so the preview is the waveform alone, starting at the pill's
///   24pt inset (the frame starts it at x 78.7, after the play button).
/// - the waveform is the recording's real samples, left-aligned over a
///   dashed baseline to the duration; the frame's mock has bursts of bars
///   separated by dashes.
/// - the pill and the controls sit ~6pt higher than drawn (see -4).
/// - no status bar; header and locale differences as in -2. The reversed
///   timeline hugs the recording row.
void main() {
  chatVerifiedGoldenTest(
    slug: 'tw-on-v0--chat-verified-5',
    arrange: (tester) async {
      tester
          .state<RecordingViewModelState>(find.byType(RecordingViewModel))
          .debugBeginRecording(
            FakeAudioRecorder(),
            duration: const Duration(seconds: 3),
            amplitudes: fakeAmplitudes(),
            paused: true,
          );
      await settleChatPage(tester);
    },
    verify: (tester) async {
      final tokens = TrustworkTokens.of(
        tester.element(find.byType(RecordingInputRow)),
      );
      expect(find.text('0:03'), findsOneWidget);
      expect(find.byTooltip('Resume'), findsOneWidget);
      expect(find.byTooltip('Pause'), findsNothing);
      final icons = tester.widgetList<TwIcon>(find.byType(TwIcon)).toList();
      final mic = icons.firstWhere((w) => w.icon == TwIcons.microphone);
      expect(mic.color, tokens.red);
      expect(mic.size, 28);
      expect(icons.map((w) => w.icon), isNot(contains(TwIcons.pauseCircle)));
      // The pill: x 22..372, 27 tall.
      final pill = tester.getRect(
        find.descendant(
          of: find.byKey(RecordingInputRow.pillKey),
          matching: find.byType(DecoratedBox),
        ),
      );
      expect(pill.left, 22);
      expect(pill.right, 372);
      expect(pill.height, RecordingInputRow.pillHeight);
      // Duration ends 24pt inside the pill (Figma 347.7).
      expect(
        tester.getRect(find.text('0:03')).right,
        moreOrLessEquals(348, epsilon: 1.5),
      );
    },
  );
}
