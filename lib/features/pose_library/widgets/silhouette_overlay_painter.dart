import 'package:flutter/material.dart';

class SilhouetteOverlayPainter extends CustomPainter {
  final bool enabled;

  SilhouetteOverlayPainter({required this.enabled});

  @override
  void paint(Canvas canvas, Size size) {
    if (!enabled) {
      return;
    }
    final paint = Paint()
      ..color = Colors.white24
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final rect = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: size.width * 0.6,
      height: size.height * 0.6,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(24)),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant SilhouetteOverlayPainter oldDelegate) {
    return oldDelegate.enabled != enabled;
  }
}
