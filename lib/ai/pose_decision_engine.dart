import 'dart:math' as math;
import 'dart:ui';

import 'package:snapyo/ai/coach_mode.dart';
import 'package:snapyo/ai/composition_analyzer.dart';
import 'package:snapyo/ai/face_service.dart';
import 'package:snapyo/ai/mediapipe_service.dart';

enum PoseIssueType {
  shoulders,
  headTilt,
  hips,
  bodyRotation,
  faceDirection,
  hands,
  centering,
  distance,
  headroom,
}

enum PoseGuidanceDirection { left, right, up, down, level, frame, none }

class PoseDecisionIssue {
  final PoseIssueType type;
  final String suggestion;
  final int priority;
  final PoseGuidanceDirection direction;

  const PoseDecisionIssue({
    required this.type,
    required this.suggestion,
    required this.priority,
    required this.direction,
  });

  Map<String, Object?> toJson() {
    return {
      'type': type.name,
      'suggestion': suggestion,
      'priority': priority,
      'direction': direction.name,
    };
  }
}

class PoseDecisionMetrics {
  final double shoulderAngle;
  final double headTilt;
  final double hipAngle;
  final double bodyRotation;
  final double faceYaw;
  final double facePitch;
  final double handAsymmetry;
  final double centerOffset;
  final double subjectSizeRatio;
  final double headroomRatio;

  const PoseDecisionMetrics({
    required this.shoulderAngle,
    required this.headTilt,
    required this.hipAngle,
    required this.bodyRotation,
    required this.faceYaw,
    required this.facePitch,
    required this.handAsymmetry,
    required this.centerOffset,
    required this.subjectSizeRatio,
    required this.headroomRatio,
  });

  Map<String, Object?> toJson() {
    return {
      'shoulderAngle': shoulderAngle,
      'headTilt': headTilt,
      'hipAngle': hipAngle,
      'bodyRotation': bodyRotation,
      'faceYaw': faceYaw,
      'facePitch': facePitch,
      'handAsymmetry': handAsymmetry,
      'centerOffset': centerOffset,
      'subjectSizeRatio': subjectSizeRatio,
      'headroomRatio': headroomRatio,
    };
  }
}

class PoseDecisionResult {
  final List<PoseDecisionIssue> issues;
  final List<String> suggestions;
  final PoseDecisionMetrics metrics;

  const PoseDecisionResult({
    required this.issues,
    required this.suggestions,
    required this.metrics,
  });

  bool get hasMajorSuggestion => suggestions.isNotEmpty;

  Map<String, Object?> toJson() {
    return {
      'issues': issues.map((value) => value.toJson()).toList(),
      'suggestions': suggestions,
      'metrics': metrics.toJson(),
    };
  }
}

class PoseDecisionEngine {
  const PoseDecisionEngine._();

  static PoseDecisionResult analyze({
    required MediaPipePoseResult? pose,
    required FaceAnalysisResult? face,
    required CompositionAnalysis composition,
    required Size frameSize,
    required CoachMode mode,
  }) {
    final primaryFace = face?.primaryFace;
    final metrics = PoseDecisionMetrics(
      shoulderAngle: _angleBetween(pose?.leftShoulder, pose?.rightShoulder),
      headTilt: (primaryFace?.roll ?? _headTiltFromPose(pose)).abs(),
      hipAngle: _angleBetween(pose?.leftHip, pose?.rightHip),
      bodyRotation: _bodyRotation(pose, primaryFace),
      faceYaw: primaryFace?.yaw ?? 0,
      facePitch: primaryFace?.pitch ?? 0,
      handAsymmetry: _handAsymmetry(pose),
      centerOffset: composition.centeringOffset,
      subjectSizeRatio: composition.subjectSizeRatio,
      headroomRatio: composition.headroomRatio,
    );

    final issues = <PoseDecisionIssue>[
      if (pose?.hasPose != true)
        PoseDecisionIssue(
          type: PoseIssueType.bodyRotation,
          suggestion: 'Face the camera',
          priority: _modePriority(100, PoseIssueType.bodyRotation, mode),
          direction: PoseGuidanceDirection.frame,
        ),
      if (primaryFace == null)
        PoseDecisionIssue(
          type: PoseIssueType.faceDirection,
          suggestion: 'Look at camera',
          priority: _modePriority(96, PoseIssueType.faceDirection, mode),
          direction: PoseGuidanceDirection.frame,
        ),
      if (metrics.shoulderAngle.abs() > 6)
        PoseDecisionIssue(
          type: PoseIssueType.shoulders,
          suggestion: 'Straighten shoulders',
          priority: _modePriority(90, PoseIssueType.shoulders, mode),
          direction: PoseGuidanceDirection.level,
        ),
      if (metrics.headTilt > 10)
        PoseDecisionIssue(
          type: PoseIssueType.headTilt,
          suggestion: 'Straighten head',
          priority: _modePriority(88, PoseIssueType.headTilt, mode),
          direction: PoseGuidanceDirection.level,
        ),
      if (metrics.faceYaw > 12)
        PoseDecisionIssue(
          type: PoseIssueType.faceDirection,
          suggestion: 'Turn slightly left',
          priority: _modePriority(87, PoseIssueType.faceDirection, mode),
          direction: PoseGuidanceDirection.left,
        ),
      if (metrics.faceYaw < -12)
        PoseDecisionIssue(
          type: PoseIssueType.faceDirection,
          suggestion: 'Turn slightly right',
          priority: _modePriority(87, PoseIssueType.faceDirection, mode),
          direction: PoseGuidanceDirection.right,
        ),
      if (metrics.facePitch > 13)
        PoseDecisionIssue(
          type: PoseIssueType.faceDirection,
          suggestion: 'Lower your chin',
          priority: _modePriority(86, PoseIssueType.faceDirection, mode),
          direction: PoseGuidanceDirection.down,
        ),
      if (metrics.facePitch < -13)
        PoseDecisionIssue(
          type: PoseIssueType.faceDirection,
          suggestion: 'Raise your chin',
          priority: _modePriority(86, PoseIssueType.faceDirection, mode),
          direction: PoseGuidanceDirection.up,
        ),
      if (metrics.hipAngle.abs() > 7)
        PoseDecisionIssue(
          type: PoseIssueType.hips,
          suggestion: 'Level your hips',
          priority: _modePriority(70, PoseIssueType.hips, mode),
          direction: PoseGuidanceDirection.level,
        ),
      if (metrics.bodyRotation > 0.18)
        PoseDecisionIssue(
          type: PoseIssueType.bodyRotation,
          suggestion: 'Face the camera',
          priority: _modePriority(84, PoseIssueType.bodyRotation, mode),
          direction: PoseGuidanceDirection.frame,
        ),
      if (metrics.handAsymmetry > 0.24)
        PoseDecisionIssue(
          type: PoseIssueType.hands,
          suggestion: 'Balance your arms',
          priority: _modePriority(52, PoseIssueType.hands, mode),
          direction: PoseGuidanceDirection.none,
        ),
      ..._compositionIssues(composition, frameSize, mode),
    ];

    final ranked = _dedupeIssues(issues)
      ..sort((a, b) => b.priority.compareTo(a.priority));
    final topIssues = ranked.take(3).toList(growable: false);

    return PoseDecisionResult(
      issues: topIssues,
      suggestions: topIssues
          .map((value) => value.suggestion)
          .toList(growable: false),
      metrics: metrics,
    );
  }

  static List<PoseDecisionIssue> _compositionIssues(
    CompositionAnalysis composition,
    Size frameSize,
    CoachMode mode,
  ) {
    final bounds = composition.subjectBounds;
    if (bounds == null || frameSize.isEmpty) {
      return const [];
    }

    final center = bounds.center;
    final dx = (center.dx - frameSize.width / 2) / frameSize.width;
    final dy = (center.dy - frameSize.height / 2) / frameSize.height;

    return [
      if (dx > 0.08)
        PoseDecisionIssue(
          type: PoseIssueType.centering,
          suggestion: 'Move left',
          priority: _modePriority(86, PoseIssueType.centering, mode),
          direction: PoseGuidanceDirection.left,
        ),
      if (dx < -0.08)
        PoseDecisionIssue(
          type: PoseIssueType.centering,
          suggestion: 'Move right',
          priority: _modePriority(86, PoseIssueType.centering, mode),
          direction: PoseGuidanceDirection.right,
        ),
      if (composition.subjectSizeRatio < 0.30)
        PoseDecisionIssue(
          type: PoseIssueType.distance,
          suggestion: 'Move closer',
          priority: _modePriority(82, PoseIssueType.distance, mode),
          direction: PoseGuidanceDirection.frame,
        ),
      if (composition.subjectSizeRatio > 0.78)
        PoseDecisionIssue(
          type: PoseIssueType.distance,
          suggestion: 'Step back',
          priority: _modePriority(82, PoseIssueType.distance, mode),
          direction: PoseGuidanceDirection.frame,
        ),
      if (composition.headroomRatio > 0.20 || dy > 0.10)
        PoseDecisionIssue(
          type: PoseIssueType.headroom,
          suggestion: 'Raise camera',
          priority: _modePriority(76, PoseIssueType.headroom, mode),
          direction: PoseGuidanceDirection.up,
        ),
      if (composition.headroomRatio < 0.05 || dy < -0.12)
        PoseDecisionIssue(
          type: PoseIssueType.headroom,
          suggestion: 'Lower camera',
          priority: _modePriority(76, PoseIssueType.headroom, mode),
          direction: PoseGuidanceDirection.down,
        ),
    ];
  }

  static int _modePriority(int base, PoseIssueType type, CoachMode mode) {
    final delta = switch (mode) {
      CoachMode.linkedIn => switch (type) {
        PoseIssueType.shoulders ||
        PoseIssueType.headTilt ||
        PoseIssueType.faceDirection => 18,
        PoseIssueType.centering => 14,
        PoseIssueType.distance || PoseIssueType.headroom => 4,
        _ => 0,
      },
      CoachMode.travel => switch (type) {
        PoseIssueType.centering ||
        PoseIssueType.distance ||
        PoseIssueType.headroom => 18,
        PoseIssueType.shoulders || PoseIssueType.hips => 6,
        _ => 0,
      },
      CoachMode.product => switch (type) {
        PoseIssueType.centering ||
        PoseIssueType.distance ||
        PoseIssueType.headroom => 20,
        PoseIssueType.faceDirection => -8,
        _ => 0,
      },
      CoachMode.portrait => switch (type) {
        PoseIssueType.faceDirection || PoseIssueType.headTilt => 12,
        PoseIssueType.shoulders => 8,
        _ => 0,
      },
    };
    return (base + delta).clamp(0, 120);
  }

  static List<PoseDecisionIssue> _dedupeIssues(List<PoseDecisionIssue> issues) {
    final bySuggestion = <String, PoseDecisionIssue>{};
    for (final issue in issues) {
      final previous = bySuggestion[issue.suggestion];
      if (previous == null || previous.priority < issue.priority) {
        bySuggestion[issue.suggestion] = issue;
      }
    }
    return bySuggestion.values.toList(growable: false);
  }

  static double _angleBetween(PoseLandmarkData? left, PoseLandmarkData? right) {
    if (!_visible(left) || !_visible(right)) return 0;
    final radians = math.atan2(left!.y - right!.y, left.x - right.x);
    final normalized = radians.abs() > math.pi / 2
        ? radians - math.pi * radians.sign
        : radians;
    return normalized * 180 / math.pi;
  }

  static double _headTiltFromPose(MediaPipePoseResult? pose) {
    return _angleBetween(pose?.leftEye, pose?.rightEye).abs();
  }

  static double _bodyRotation(
    MediaPipePoseResult? pose,
    FaceDetectionValue? face,
  ) {
    final faceYaw = ((face?.yaw ?? 0).abs() / 45).clamp(0.0, 1.0);
    final leftShoulder = pose?.leftShoulder;
    final rightShoulder = pose?.rightShoulder;
    if (!_visible(leftShoulder) || !_visible(rightShoulder)) return faceYaw;
    return math.max(faceYaw, (leftShoulder!.z - rightShoulder!.z).abs());
  }

  static double _handAsymmetry(MediaPipePoseResult? pose) {
    final leftWrist = pose?.leftWrist;
    final rightWrist = pose?.rightWrist;
    final leftShoulder = pose?.leftShoulder;
    final rightShoulder = pose?.rightShoulder;
    if (!_visible(leftWrist) ||
        !_visible(rightWrist) ||
        !_visible(leftShoulder) ||
        !_visible(rightShoulder)) {
      return 0;
    }
    final leftDrop = (leftWrist!.y - leftShoulder!.y).abs();
    final rightDrop = (rightWrist!.y - rightShoulder!.y).abs();
    return (leftDrop - rightDrop).abs().clamp(0.0, 1.0);
  }

  static bool _visible(PoseLandmarkData? landmark) {
    return landmark != null && landmark.visibility > 0.45;
  }
}
