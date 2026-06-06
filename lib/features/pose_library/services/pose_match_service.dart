import 'package:snapyo/core/models/pose_match.dart';

import '../models/pose_definition.dart';

class PoseMatchService {
  const PoseMatchService._();

  static PoseMatch scorePose({
    required PoseDefinition definition,
    required Map<String, double?> liveAngles,
  }) {
    final scores = <double>[];
    String? worstJoint;
    double? worstDeviation;

    for (final entry in definition.keyAngles.entries) {
      final live = liveAngles[entry.key];
      if (live == null) {
        continue;
      }
      final range = entry.value;
      final minAngle = range.first.toDouble();
      final maxAngle = range.last.toDouble();
      final score = _scoreAngle(live, minAngle, maxAngle);
      scores.add(score);
      final deviation = _deviationFromRange(live, minAngle, maxAngle);
      if (worstDeviation == null || deviation > worstDeviation) {
        worstDeviation = deviation;
        worstJoint = entry.key;
      }
    }

    final score = scores.isEmpty
        ? 0.0
        : scores.reduce((a, b) => a + b) / scores.length;
    return PoseMatch(
      poseId: definition.id,
      score: score,
      worstJoint: worstJoint,
      deviation: worstDeviation,
    );
  }

  static double _scoreAngle(double actual, double minimum, double maximum) {
    if (actual >= minimum && actual <= maximum) {
      return 100;
    }
    final deviation = _deviationFromRange(actual, minimum, maximum);
    return (100 - deviation * 3).clamp(0, 100);
  }

  static double _deviationFromRange(
    double actual,
    double minimum,
    double maximum,
  ) {
    if (actual < minimum) {
      return minimum - actual;
    }
    if (actual > maximum) {
      return actual - maximum;
    }
    return 0;
  }
}
