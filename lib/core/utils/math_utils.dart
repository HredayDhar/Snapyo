import 'dart:math';
import 'dart:ui';

double clampDouble(double value, double min, double max) {
  return value < min ? min : (value > max ? max : value);
}

double degrees(double radians) {
  return radians * 180 / pi;
}

Offset vectorSubtract(Offset a, Offset b) {
  return Offset(a.dx - b.dx, a.dy - b.dy);
}

double dotProduct(Offset a, Offset b) {
  return a.dx * b.dx + a.dy * b.dy;
}

double crossProduct(Offset a, Offset b) {
  return a.dx * b.dy - a.dy * b.dx;
}
