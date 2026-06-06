import 'package:flutter/material.dart';

class GridOverlayPainter extends CustomPainter {
  const GridOverlayPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white24
      ..strokeWidth = 1;
    final dx = size.width / 3;
    final dy = size.height / 3;
    for (var i = 1; i < 3; i += 1) {
      canvas.drawLine(Offset(dx * i, 0), Offset(dx * i, size.height), paint);
      canvas.drawLine(Offset(0, dy * i), Offset(size.width, dy * i), paint);
    }
  }

  @override
  bool shouldRepaint(covariant GridOverlayPainter oldDelegate) => false;
}
