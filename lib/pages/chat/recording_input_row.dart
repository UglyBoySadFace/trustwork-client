import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/chat/chat_input_row.dart';
import 'package:fluffychat/pages/chat/recording_view_model.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';

/// The voice-recording composer (CHAT_verified-4 `456:2501` while recording,
/// -5 `456:2922` once paused): a status line over a row of delete · pause or
/// resume · send.
///
/// - Recording: the timer on the left and the live waveform (newest bar at
///   the right) over a dashed baseline. The centre control is the red pause
///   ring.
/// - Paused: a pill like the composer field holding the whole recording's
///   waveform and its duration. The centre control is the red microphone,
///   which resumes. The frame's play button and green playhead are left out:
///   the recorder has no playback.
class RecordingInputRow extends StatelessWidget {
  final RecordingViewModelState state;
  final Future<void> Function(String, int, List<int>, String?) onSend;

  /// The status line starts 7pt below the pill's top: both end at the same
  /// 34pt gap above the controls (Figma 735 vs 728).
  static const double _statusTop = 7;

  /// Room above the controls: pill top (728) to the controls row (783).
  static const double _statusAreaHeight = 55;

  /// The controls: 28pt glyphs in 40pt tall, 48pt wide tap slots.
  static const double controlsHeight = 40;
  static const double _slotWidth = 48;

  /// Figma lays the glyphs out at x 49 (bin, 24 wide), 181 (pause, 28) and
  /// 317 (send, 28), inside the chat's 8pt side margin and the 48pt slots.
  static const EdgeInsetsDirectional _controlsPadding =
      EdgeInsetsDirectional.only(start: 29, end: 30);

  /// Timer 32pt from the edge, waveform from x 141 to 361 (the margin
  /// already takes 8).
  static const double _statusInset = 24;
  static const double _timerWidth = 109;

  /// The paused pill: 350 wide at x 22, radius and fill of the composer
  /// field, 27 tall, content inset 24 (Figma 456:3172).
  static const double pillHeight = 27;
  static const pillKey = ValueKey('recording-pill');
  static const EdgeInsetsDirectional _pillMargin = EdgeInsetsDirectional.only(
    start: 14,
    end: 13,
  );
  static const double _pillInset = 24;

  /// The recording waveform: 1px bars every 2px, 22 tall at most, over a
  /// dashed baseline. In the pill it is 9 tall.
  static const double waveHeight = 22;
  static const double pillWaveHeight = 9;

  const RecordingInputRow({
    required this.state,
    required this.onSend,
    super.key,
  });

  /// `m:ss`, as the frames draw it.
  static String formatDuration(Duration duration) =>
      '${duration.inMinutes}:${(duration.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final tokens = TrustworkTokens.of(context);
    final brightness = Theme.of(context).brightness;
    final textColor = brightness == Brightness.dark
        ? tokens.white
        : tokens.onSurfaceStrong;
    final time = formatDuration(state.duration);

    return Column(
      mainAxisSize: .min,
      children: [
        SizedBox(
          height: _statusAreaHeight,
          child: Align(
            alignment: AlignmentDirectional.topStart,
            child: state.isPaused
                ? _pill(tokens, brightness, textColor, time)
                : Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: _statusInset,
                      end: _statusInset,
                      top: _statusTop,
                    ),
                    child: SizedBox(
                      height: waveHeight,
                      child: Row(
                        children: [
                          SizedBox(
                            width: _timerWidth,
                            child: Text(
                              time,
                              maxLines: 1,
                              style: TextStyle(
                                fontFamily: TrustworkTokens.fontFamily,
                                fontSize: 16,
                                height: 1,
                                fontWeight: FontWeight.w400,
                                letterSpacing: 0,
                                color: textColor,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                          Expanded(
                            child: RecordingWaveform(
                              amplitudes: state.amplitudeTimeline,
                              color: tokens.neutralDark2,
                              height: waveHeight,
                              fit: false,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        ),
        Padding(
          padding: _controlsPadding,
          child: Row(
            mainAxisAlignment: .spaceBetween,
            children: [
              _ControlButton(
                tooltip: l10n.cancel,
                onPressed: state.cancel,
                icon: TwIcon(
                  TwIcons.bin,
                  size: 24,
                  color: tokens.neutralDark2,
                ),
              ),
              if (state.isPaused)
                _ControlButton(
                  tooltip: l10n.resume,
                  onPressed: state.resume,
                  icon: TwIcon(
                    TwIcons.microphone,
                    size: 28,
                    color: tokens.red,
                  ),
                )
              else
                _ControlButton(
                  tooltip: l10n.pause,
                  onPressed: state.pause,
                  icon: TwIcon(
                    TwIcons.pauseCircle,
                    size: 28,
                    color: tokens.red,
                  ),
                ),
              ComposerSendButton(
                tooltip: l10n.sendAudio,
                busy: state.isSending,
                slotWidth: _slotWidth,
                slotHeight: controlsHeight,
                onPressed: () => state.stopAndSend(onSend),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _pill(
    TrustworkTokens tokens,
    Brightness brightness,
    Color textColor,
    String time,
  ) {
    return Container(
      key: pillKey,
      height: pillHeight,
      margin: _pillMargin,
      padding: const EdgeInsets.symmetric(horizontal: _pillInset),
      decoration: BoxDecoration(
        color: ChatInputRow.fieldColorFor(tokens, brightness),
        borderRadius: BorderRadius.circular(ChatInputRow.fieldRadius),
      ),
      child: Row(
        children: [
          Expanded(
            child: RecordingWaveform(
              amplitudes: state.amplitudeTimeline,
              color: tokens.neutralDark2,
              height: pillWaveHeight,
              fit: true,
            ),
          ),
          const SizedBox(width: 23),
          Text(
            time,
            maxLines: 1,
            style: TextStyle(
              fontFamily: TrustworkTokens.fontFamily,
              fontSize: 9,
              height: 1,
              fontWeight: FontWeight.w500,
              letterSpacing: 0,
              color: textColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// A [RecordingInputRow] control: a glyph in a 48 × 40 tap slot.
class _ControlButton extends StatelessWidget {
  final String tooltip;
  final VoidCallback onPressed;
  final Widget icon;

  const _ControlButton({
    required this.tooltip,
    required this.onPressed,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    const size = Size(
      RecordingInputRow._slotWidth,
      RecordingInputRow.controlsHeight,
    );
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        padding: EdgeInsets.zero,
        minimumSize: size,
        maximumSize: size,
        fixedSize: size,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.standard,
      ),
      icon: icon,
    );
  }
}

/// A dashed baseline with 1px amplitude bars every 2px, centred on it.
///
/// [amplitudes] run 1..100 (see [RecordingViewModelState.amplitudeTimeline]).
/// With [fit] false the newest sample sits at the right edge and older ones
/// scroll off to the left (live recording). With [fit] true the whole
/// recording is squeezed into the width, one bar per bucket's loudest sample
/// (the paused preview).
class RecordingWaveform extends StatelessWidget {
  final List<double> amplitudes;
  final Color color;
  final double height;
  final bool fit;

  const RecordingWaveform({
    required this.amplitudes,
    required this.color,
    required this.height,
    required this.fit,
    super.key,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    width: double.infinity,
    child: CustomPaint(
      painter: _WaveformPainter(
        amplitudes: List.of(amplitudes),
        color: color,
        fit: fit,
      ),
    ),
  );
}

class _WaveformPainter extends CustomPainter {
  final List<double> amplitudes;
  final Color color;
  final bool fit;

  static const double _pitch = 2;
  static const double _dash = 3;
  static const double _dashGap = 2;

  _WaveformPainter({
    required this.amplitudes,
    required this.color,
    required this.fit,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final midY = size.height / 2;
    final baseline = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += _dash + _dashGap) {
      canvas.drawLine(
        Offset(x, midY),
        Offset(math.min(x + _dash, size.width), midY),
        baseline,
      );
    }

    final slots = (size.width / _pitch).floor();
    if (slots <= 0 || amplitudes.isEmpty) return;
    final List<double> bars;
    if (fit && amplitudes.length > slots) {
      bars = [
        for (var i = 0; i < slots; i++)
          amplitudes
              .sublist(
                (i * amplitudes.length / slots).floor(),
                math.max(
                  (i * amplitudes.length / slots).floor() + 1,
                  ((i + 1) * amplitudes.length / slots).floor(),
                ),
              )
              .reduce(math.max),
      ];
    } else {
      bars = amplitudes.length > slots
          ? amplitudes.sublist(amplitudes.length - slots)
          : amplitudes;
    }

    final paint = Paint()..color = color;
    // The live view hugs the right edge; the preview starts at the left.
    final startX = fit ? 0.0 : size.width - bars.length * _pitch;
    for (var i = 0; i < bars.length; i++) {
      final h = (size.height * bars[i] / 100).clamp(2.0, size.height);
      canvas.drawRect(
        Rect.fromLTWH(startX + i * _pitch, midY - h / 2, 1, h),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_WaveformPainter old) =>
      old.color != color ||
      old.fit != fit ||
      !listEquals(old.amplitudes, amplitudes);
}
