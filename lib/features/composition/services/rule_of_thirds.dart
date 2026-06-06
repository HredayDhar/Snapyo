import 'dart:ui';

class RuleOfThirds {
  const RuleOfThirds._();

  static List<Offset> powerPoints(Size size) {
    final width = size.width;
    final height = size.height;
    return [
      Offset(width / 3, height / 3),
      Offset(2 * width / 3, height / 3),
      Offset(width / 3, 2 * height / 3),
      Offset(2 * width / 3, 2 * height / 3),
    ];
  }

  static Offset nearestPowerPoint(Offset subject, Size frameSize) {
    final points = powerPoints(frameSize);
    var best = points.first;
    var bestDist = (subject - best).distance;
    for (final point in points.skip(1)) {
      final distance = (subject - point).distance;
      if (distance < bestDist) {
        bestDist = distance;
        best = point;
      }
    }
    return best;
  }

  static bool isWithinThreshold(Offset subject, Size frameSize) {
    final threshold = frameSize.shortestSide * 0.08;
    return (subject - nearestPowerPoint(subject, frameSize)).distance <=
        threshold;
  }
}
