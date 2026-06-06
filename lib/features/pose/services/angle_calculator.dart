import 'dart:math';
import 'dart:ui';

import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

class AngleCalculator {
  const AngleCalculator._();

  static double? angle(PoseLandmark a, PoseLandmark b, PoseLandmark c) {
    if (a.likelihood <= 0.5 || b.likelihood <= 0.5 || c.likelihood <= 0.5) {
      return null;
    }

    final vectorAB = _vector(a, b);
    final vectorCB = _vector(c, b);
    final cross = _crossProduct(vectorAB, vectorCB).abs();
    final dot = _dotProduct(vectorAB, vectorCB);
    final radians = atan2(cross, dot);
    return radians * 180 / pi;
  }

  static Offset _vector(PoseLandmark from, PoseLandmark to) {
    return Offset(to.x - from.x, to.y - from.y);
  }

  static double _crossProduct(Offset a, Offset b) {
    return a.dx * b.dy - a.dy * b.dx;
  }

  static double _dotProduct(Offset a, Offset b) {
    return a.dx * b.dx + a.dy * b.dy;
  }
}
