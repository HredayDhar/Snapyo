import 'dart:ui';

class GoldenRatio {
  const GoldenRatio._();

  static Offset focalPoint(Size size) {
    return Offset(size.width * 0.382, size.height * 0.382);
  }

  static bool isNearGoldenRatio(Offset subject, Size frameSize) {
    final target = focalPoint(frameSize);
    return (subject - target).distance <= frameSize.shortestSide * 0.1;
  }
}
