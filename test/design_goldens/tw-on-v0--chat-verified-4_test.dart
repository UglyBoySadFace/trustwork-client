// ignore_for_file: file_names

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/pages/chat/recording_input_row.dart';
import 'package:fluffychat/pages/chat/recording_view_model.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import '../utils/fake_audio_recorder.dart';
import 'chat_verified_goldens.dart';

/// CHAT_verified-4 (456:2501): recording a voice message. The composer is
/// replaced by the timer ("0:03") and the live waveform over a dashed
/// baseline; under them delete (grey bin), pause (red ring) and the round
/// blue send.
///
/// Expected differences from the design PNG:
/// - the waveform is the recording's real samples (3s, newest at the right
///   edge) over a dashed baseline spanning the width; the frame mocks two
///   bursts of bars with dashes between them.
/// - the controls row sits ~6pt higher than drawn: it keeps 40pt tap slots
///   (glyphs stay 24/28/28) and rests on the 34pt home-indicator inset, where
///   the frame ends the glyphs 1pt above it. The pause ring is 1pt right of
///   x 195, between the equal side slots.
/// - no status bar; header and locale differences as in -2. The reversed
///   timeline hugs the recording row, so the bubbles sit lower than in the
///   frame.
void main() {
  chatVerifiedGoldenTest(
    slug: 'tw-on-v0--chat-verified-4',
    arrange: (tester) async {
      tester
          .state<RecordingViewModelState>(find.byType(RecordingViewModel))
          .debugBeginRecording(
            FakeAudioRecorder(),
            duration: const Duration(seconds: 3),
            amplitudes: fakeAmplitudes(),
            ticking: false,
          );
      await settleChatPage(tester);
    },
    verify: (tester) async {
      final tokens = TrustworkTokens.of(
        tester.element(find.byType(RecordingInputRow)),
      );
      expect(find.text('0:03'), findsOneWidget);
      expect(find.byTooltip('Pause'), findsOneWidget);
      expect(find.byTooltip('Resume'), findsNothing);
      expect(find.byTooltip('Send audio'), findsOneWidget);
      final icons = tester.widgetList<TwIcon>(find.byType(TwIcon)).toList();
      expect(icons.map((w) => w.icon), contains(TwIcons.bin));
      final pause = icons.firstWhere((w) => w.icon == TwIcons.pauseCircle);
      expect(pause.color, tokens.red);
      expect(pause.size, 28);
      // Figma: bin x 49, pause ring x 181 (centre 195), send x 317, all 28
      // tall glyph rows at y 789.
      expect(
        tester.getCenter(find.byTooltip('Pause')).dx,
        moreOrLessEquals(196, epsilon: 1.5),
      );
      expect(
        tester.getCenter(find.byTooltip('Cancel')).dx,
        moreOrLessEquals(61),
      );
      expect(
        tester.getCenter(find.byTooltip('Send audio')).dx,
        moreOrLessEquals(331),
      );
      // Timer at x 32.
      expect(tester.getTopLeft(find.text('0:03')).dx, 32);
    },
  );
}
