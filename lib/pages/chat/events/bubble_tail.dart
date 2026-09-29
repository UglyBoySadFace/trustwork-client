import 'package:flutter/material.dart';

/// Which side of its bubble a [BubbleTail] sits on, relative to the text
/// direction: incoming bubbles have it at the start, own bubbles at the end.
enum BubbleTailSide { start, end }

/// The 10px right triangle under a chat bubble's bottom corner
/// (`design/figma/assets/chat_bubble_tail_{incoming,outgoing}.svg`):
/// `M10 10V0L0 10H10Z` for incoming and its mirror for outgoing. Its
/// vertical edge sits flush with the bubble, its base on the bubble's bottom
/// edge.
class BubbleTail extends StatelessWidget {
  const BubbleTail({super.key, required this.side, required this.color});

  final BubbleTailSide side;
  final Color color;

  static const double size = 10;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // The visual side the tail points to: incoming (start) points left in
    // LTR, own (end) points right.
    final pointsLeft = (side == BubbleTailSide.start) != rtl;
    return CustomPaint(
      size: const Size.square(size),
      painter: _BubbleTailPainter(color: color, pointsLeft: pointsLeft),
    );
  }
}

class _BubbleTailPainter extends CustomPainter {
  const _BubbleTailPainter({required this.color, required this.pointsLeft});

  final Color color;
  final bool pointsLeft;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = pointsLeft
        // M10 10V0L0 10H10Z
        ? (Path()
            ..moveTo(w, h)
            ..lineTo(w, 0)
            ..lineTo(0, h)
            ..close())
        // M0 10V0L10 10H0Z
        : (Path()
            ..moveTo(0, h)
            ..lineTo(0, 0)
            ..lineTo(w, h)
            ..close());
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_BubbleTailPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.pointsLeft != pointsLeft;
}
