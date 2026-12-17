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

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF2878FF),
          Color(0xFF536BFF),
          Color(0xFF7657F5),
          Color(0xFF9855E8),
        ],
        stops: [0, .38, .72, 1],
      ).createShader(const Rect.fromLTWH(12, 12, 76, 76));

    // Six rounded, interwoven-looking arms form a balanced knot.
    final arm = Path()
      ..moveTo(0, -35)
      ..cubicTo(15, -35, 25, -23, 18, -11)
      ..cubicTo(13, -3, 5, -2, 0, 0)
      ..cubicTo(-5, 2, -13, 3, -18, 11)
      ..cubicTo(-25, 23, -15, 35, 0, 35);

    for (var i = 0; i < 6; i++) {
      canvas.save();
      canvas.translate(50, 50);
      canvas.rotate(i * math.pi / 3);
      canvas.drawPath(arm, paint);
      canvas.restore();
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _NexaAILogoPainter oldDelegate) =>
      background != oldDelegate.background;
}
