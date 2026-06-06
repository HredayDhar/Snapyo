import 'dart:ui';

import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:snapyo/core/models/composition_result.dart';
import 'package:snapyo/core/utils/extensions.dart';
import 'package:snapyo/features/composition/services/golden_ratio.dart';
import 'package:snapyo/features/composition/services/rule_of_thirds.dart';

class CompositionAnalyser {
  const CompositionAnalyser._();

  static CompositionResult analyse(Pose pose, Size frameSize) {
    final subjectPoint = _subjectReferencePoint(pose, frameSize);
    final isOnThird = RuleOfThirds.isWithinThreshold(subjectPoint, frameSize);
    final isOnGolden = GoldenRatio.isNearGoldenRatio(subjectPoint, frameSize);
    final headroomRatio = _headroomRatio(pose, frameSize);
    final moveDirection = _resolveMoveDirection(subjectPoint, frameSize);

    return CompositionResult(
      isOnThird: isOnThird,
      isOnGoldenRatio: isOnGolden,
      headroomRatio: headroomRatio,
      moveDirection: moveDirection,
      targetPoint: subjectPoint,
    );
  }

  static Offset _subjectReferencePoint(Pose pose, Size frameSize) {
    final nose = pose.nose;
    if (nose != null && nose.likelihood > 0.6) {
      return Offset(nose.x, nose.y);
    }

    final left = pose.leftShoulder;
    final right = pose.rightShoulder;
    if (left != null &&
        right != null &&
        left.likelihood > 0.5 &&
        right.likelihood > 0.5) {
      return Offset((left.x + right.x) / 2, (left.y + right.y) / 2);
    }

    return Offset(frameSize.width / 2, frameSize.height / 2);
  }

  static double _headroomRatio(Pose pose, Size frameSize) {
    final nose = pose.nose;
    if (nose == null) {
      return 0;
    }
    return nose.y / frameSize.height;
  }

  static MoveDirection _resolveMoveDirection(Offset point, Size frameSize) {
    final center = Offset(frameSize.width / 2, frameSize.height / 2);
    final dx = point.dx - center.dx;
    final dy = point.dy - center.dy;
    if (dx.abs() > dy.abs()) {
      if (dx > 16) return MoveDirection.right;
      if (dx < -16) return MoveDirection.left;
    } else {
      if (dy > 16) return MoveDirection.down;
      if (dy < -16) return MoveDirection.up;
    }
    return MoveDirection.none;
  }
}
