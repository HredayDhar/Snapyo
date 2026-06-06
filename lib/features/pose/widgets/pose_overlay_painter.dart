import 'package:flutter/material.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

class PoseOverlayPainter extends CustomPainter {
  final Pose? pose;

  PoseOverlayPainter({required this.pose});

  @override
  void paint(Canvas canvas, Size size) {
    final currentPose = pose;
    if (currentPose == null) {
      return;
    }
    final pointPaint = Paint()
      ..color = Colors.lightBlueAccent
      ..style = PaintingStyle.fill;
    for (final landmark in currentPose.landmarks.values) {
      canvas.drawCircle(Offset(landmark.x, landmark.y), 4, pointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant PoseOverlayPainter oldDelegate) {
    return oldDelegate.pose != pose;
  }
}
