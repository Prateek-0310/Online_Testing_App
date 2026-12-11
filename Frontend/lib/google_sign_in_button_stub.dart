import 'dart:math' as math;

import 'package:flutter/material.dart';

class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({
    required this.enabled,
    required this.onPressed,
    super.key,
  });

  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: enabled ? onPressed : null,
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF3C4043),
        disabledForegroundColor: const Color(0xFF9AA0A6),
        backgroundColor: Colors.white,
        disabledBackgroundColor: const Color(0xFFF1F3F4),
        side: const BorderSide(color: Color(0xFFDADCE0)),
        minimumSize: const Size.fromHeight(49),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      icon: const CustomPaint(
        size: Size.square(20),
        painter: _GoogleMarkPainter(),
      ),
      label: const Text(
        'Continue with Google',
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ),
    );
  }
}

class _GoogleMarkPainter extends CustomPainter {
  const _GoogleMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide * 0.37;
    final bounds = Rect.fromCircle(center: center, radius: radius);
    const strokeWidth = 3.2;

    void drawArc(Color color, double start, double sweep) {
      canvas.drawArc(
        bounds,
        start,
        sweep,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round,
      );
    }

    drawArc(const Color(0xFFEA4335), -math.pi / 2, math.pi / 2);
    drawArc(const Color(0xFFFBBC05), math.pi, math.pi / 2);
    drawArc(const Color(0xFF34A853), math.pi / 2, math.pi / 2);
    drawArc(const Color(0xFF4285F4), 0, math.pi / 2);
    canvas.drawLine(
      Offset(center.dx, center.dy),
      Offset(size.width, center.dy),
      Paint()
        ..color = const Color(0xFF4285F4)
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _GoogleMarkPainter oldDelegate) => false;
}
