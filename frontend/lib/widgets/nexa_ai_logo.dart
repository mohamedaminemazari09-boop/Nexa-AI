import 'dart:math' as math;
import 'package:flutter/material.dart';

class NexaAILogo extends StatelessWidget {
  const NexaAILogo({super.key, this.size = 72, this.background = false});
  final double size;
  final bool background;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(painter: _NexaAILogoPainter(background: background)),
  );
}

class _NexaAILogoPainter extends CustomPainter {
  const _NexaAILogoPainter({required this.background});
  final bool background;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 100;
    canvas.save();
    canvas.scale(scale, scale);

    if (background) {
      final bg = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF111B31), Color(0xFF211638)],
        ).createShader(const Rect.fromLTWH(0, 0, 100, 100));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(1, 1, 98, 98),
          const Radius.circular(27),
        ),
        bg,
      );
    }

    final gradient = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color(0xFF2878FF),
        Color(0xFF536BFF),
        Color(0xFF7657F5),
        Color(0xFF9855E8),
      ],
      stops: [0, .38, .72, 1],
    );

    // A clear circular frame around the interwoven Nexa AI symbol.
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.6
      ..shader = gradient.createShader(const Rect.fromLTWH(3, 3, 94, 94));
    canvas.drawCircle(const Offset(50, 50), 46, ring);

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..shader = gradient.createShader(const Rect.fromLTWH(10, 10, 80, 80));

    // Six interwoven curved arms inside the circular frame.
    final loop = Path()
      ..moveTo(0, -34)
      ..cubicTo(13, -34, 22, -25, 22, -13)
      ..cubicTo(22, -5, 15, 0, 7, 4)
      ..cubicTo(0, 8, -5, 14, -5, 22)
      ..cubicTo(-5, 31, 2, 36, 10, 36);

    for (var i = 0; i < 6; i++) {
      canvas.save();
      canvas.translate(50, 50);
      canvas.rotate(i * math.pi / 3);
      canvas.drawPath(loop, stroke);
      canvas.restore();
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _NexaAILogoPainter oldDelegate) =>
      background != oldDelegate.background;
}
