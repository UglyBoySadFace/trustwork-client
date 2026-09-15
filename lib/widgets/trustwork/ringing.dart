import 'package:flutter/material.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';

/// Figma `ringing` variants. [ringing02] shows the bell with both wave pairs,
/// [ringing03] the bell alone, [ringing04] the bell with the inner waves.
enum RingingFrame { ringing02, ringing03, ringing04 }

/// Figma `ringing` (68:850): a 12px bell at 60% opacity whose sound waves
/// animate. The prototype loops `02 → 02 → 03 → 04` with a 100ms
/// AFTER_TIMEOUT plus a 100ms transition per step, so each step lasts
/// [stepDuration].
class Ringing extends StatefulWidget {
  final double size;

  /// Glyph colour; defaults to `White`, as in Figma.
  final Color? color;

  /// When false, [frame] is drawn statically (goldens, reduced motion).
  final bool animate;
  final RingingFrame frame;

  const Ringing({
    this.size = 12,
    this.color,
    this.animate = true,
    this.frame = RingingFrame.ringing02,
    super.key,
  });

  static const Duration stepDuration = Duration(milliseconds: 200);

  /// Prototype order: `68:801 (02) → 68:802 (02) → 68:803 (03) → 68:804 (04)`.
  static const List<RingingFrame> sequence = [
    RingingFrame.ringing02,
    RingingFrame.ringing02,
    RingingFrame.ringing03,
    RingingFrame.ringing04,
  ];

  static const double opacity = 0.6;

  /// Frame shown [elapsed] into the loop.
  static RingingFrame frameAt(Duration elapsed) {
    final step =
        elapsed.inMicroseconds ~/ stepDuration.inMicroseconds % sequence.length;
    return sequence[step];
  }

  @override
  State<Ringing> createState() => _RingingState();
}

class _RingingState extends State<Ringing> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Ringing.stepDuration * Ringing.sequence.length,
    );
    if (widget.animate) _controller.repeat();
  }

  @override
  void didUpdateWidget(Ringing oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.animate && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? TrustworkTokens.of(context).white;
    Widget paint(RingingFrame frame) => CustomPaint(
      size: Size.square(widget.size),
      painter: RingingPainter(frame: frame, color: color),
    );
    return Opacity(
      opacity: Ringing.opacity,
      child: widget.animate
          ? AnimatedBuilder(
              animation: _controller,
              builder: (context, _) => paint(
                Ringing.sequence[(_controller.value * Ringing.sequence.length)
                        .floor() %
                    Ringing.sequence.length],
              ),
            )
          : paint(widget.frame),
    );
  }
}

/// Draws the Figma bell vectors on a 12x12 grid (66:769–66:774).
class RingingPainter extends CustomPainter {
  final RingingFrame frame;
  final Color color;

  const RingingPainter({required this.frame, required this.color});

  bool get showInnerWaves => frame != RingingFrame.ringing03;

  bool get showOuterWaves => frame == RingingFrame.ringing02;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 12, size.height / 12);
    final fill = Paint()..color = color;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..strokeCap = StrokeCap.round;

    // Bell body (2,1.8 8x8.5) and clapper (5,10.8 2x1.2).
    final body = Path()
      ..moveTo(6, 1.8)
      ..cubicTo(3.9, 1.8, 3, 3.6, 3, 5.4)
      ..lineTo(3, 7.6)
      ..lineTo(2, 9)
      ..lineTo(2, 10.3)
      ..lineTo(10, 10.3)
      ..lineTo(10, 9)
      ..lineTo(9, 7.6)
      ..lineTo(9, 5.4)
      ..cubicTo(9, 3.6, 8.1, 1.8, 6, 1.8)
      ..close();
    canvas.drawPath(body, fill);
    canvas.drawRRect(
      RRect.fromLTRBR(5, 10.8, 7, 12, const Radius.circular(0.6)),
      fill,
    );

    if (showInnerWaves) {
      // 66:769 (1.8,1.5 2.2x2.2) and 66:771 (8,1.5 2.3x2.2).
      canvas.drawLine(const Offset(3.6, 1.9), const Offset(2.2, 3.3), stroke);
      canvas.drawLine(const Offset(8.4, 1.9), const Offset(9.8, 3.3), stroke);
    }
    if (showOuterWaves) {
      // 66:770 (0,0 3.2x3.2) and 66:772 (8.8,0 3.2x3.2).
      canvas.drawLine(const Offset(2.4, 0.4), const Offset(0.4, 2.4), stroke);
      canvas.drawLine(const Offset(9.6, 0.4), const Offset(11.6, 2.4), stroke);
    }
  }

  @override
  bool shouldRepaint(RingingPainter oldDelegate) =>
      oldDelegate.frame != frame || oldDelegate.color != color;
}
