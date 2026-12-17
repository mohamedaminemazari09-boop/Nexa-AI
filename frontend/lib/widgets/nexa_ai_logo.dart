import 'package:flutter/material.dart';

class NexaAILogo extends StatelessWidget {
  const NexaAILogo({super.key, this.size = 72, this.background = false});
  final double size;
  final bool background;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size, height: size,
    child: CustomPaint(painter: _NexaAILogoPainter(background: background)),
  );
}

class _NexaAILogoPainter extends CustomPainter {
  const _NexaAILogoPainter({required this.background});
  final bool background;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    canvas.save(); canvas.scale(s, s);
    if (background) {
      final bg = Paint()..shader = const LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color(0xFF111B31), Color(0xFF211638)],
      ).createShader(const Rect.fromLTWH(0, 0, 100, 100));
      canvas.drawRRect(RRect.fromRectAndRadius(
        const Rect.fromLTWH(1, 1, 98, 98), const Radius.circular(27)), bg);
    }
    final shader = const LinearGradient(
      begin: Alignment.topLeft, end: Alignment.bottomRight,
      colors: [Color(0xFF62D8FF), Color(0xFF70B8FF), Color(0xFF9A75FF), Color(0xFFC16BFF)],
      stops: [0, .38, .72, 1],
    ).createShader(const Rect.fromLTWH(12, 12, 76, 76));
    final paint = Paint()..style = PaintingStyle.stroke..strokeWidth = 5.2
      ..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round..shader = shader;
    final a = Path()..moveTo(50, 13)..cubicTo(62, 7, 76, 16, 76, 29)
      ..lineTo(76, 42)..cubicTo(76, 50, 67, 55, 60, 51)
      ..lineTo(39, 39)..cubicTo(31, 34, 31, 23, 39, 18)..cubicTo(42, 16, 46, 14, 50, 13);
    final b = Path()..moveTo(84, 43)..cubicTo(91, 55, 83, 70, 70, 73)
      ..lineTo(58, 76)..cubicTo(50, 78, 43, 72, 45, 64)
      ..lineTo(51, 40)..cubicTo(53, 31, 64, 27, 71, 33)..cubicTo(77, 36, 81, 39, 84, 43);
    final c = Path()..moveTo(50, 87)..cubicTo(38, 93, 24, 84, 24, 71)
      ..lineTo(24, 58)..cubicTo(24, 50, 33, 45, 40, 49)
      ..lineTo(61, 61)..cubicTo(69, 66, 69, 77, 61, 82)..cubicTo(58, 84, 54, 86, 50, 87);
    final d = Path()..moveTo(16, 57)..cubicTo(9, 45, 17, 30, 30, 27)
      ..lineTo(42, 24)..cubicTo(50, 22, 57, 28, 55, 36)
      ..lineTo(49, 60)..cubicTo(47, 69, 36, 73, 29, 67)..cubicTo(23, 64, 19, 61, 16, 57);
    canvas.drawPath(a, paint); canvas.drawPath(b, paint);
    canvas.drawPath(c, paint); canvas.drawPath(d, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _NexaAILogoPainter oldDelegate) =>
    background != oldDelegate.background;
}
