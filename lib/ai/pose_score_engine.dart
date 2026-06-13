import 'dart:math';
import 'dart:ui';

import 'package:snapyo/ai/composition_analyzer.dart';
import 'package:snapyo/ai/face_service.dart';
import 'package:snapyo/ai/mediapipe_service.dart';
import 'package:snapyo/ai/pose_decision_engine.dart';
import 'package:snapyo/ai/scoring_engine.dart';

class PoseScoreResult extends AiScoreResult {
  const PoseScoreResult({required super.score, required super.breakdown});
}

class PoseScoreEngine {
  const PoseScoreEngine._();

  static PoseScoreResult score({
    required MediaPipePoseResult? pose,
    required FaceAnalysisResult? face,
    required CompositionAnalysis composition,
    required PoseDecisionResult decision,
    required Size frameSize,
    required bool poseStable,
  }) {
    final posture = _postureScore(pose, decision);
    final faceDirection = _faceDirectionScore(face);
    final framing = _framingScore(composition);
    final stability = poseStable ? 100 : 0;

    final score =
        (posture * 0.40 +
                faceDirection * 0.20 +
                framing * 0.30 +
                stability * 0.10)
            .round()
            .clamp(0, 100);

    return PoseScoreResult(
      score: score,
      breakdown: {
        'postureAlignment': posture,
        'faceDirection': faceDirection,
        'framingComposition': framing,
        'stability': stability,
        'shoulderAlignment': _angleScore(
          decision.metrics.shoulderAngle.abs(),
          10,
        ),
        'hipAlignment': _angleScore(decision.metrics.hipAngle.abs(), 12),
        'subjectCentering': (100 * (1 - decision.metrics.centerOffset))
            .round()
            .clamp(0, 100),
        'faceVisibility': face?.primaryFace == null ? 0 : 100,
      },
    );
  }

  static int _postureScore(
    MediaPipePoseResult? pose,
    PoseDecisionResult decision,
  ) {
    if (pose?.hasPose != true) return 0;
    final shoulder = _angleScore(decision.metrics.shoulderAngle.abs(), 10);
    final head = _angleScore(decision.metrics.headTilt.abs(), 14);
    final hip = _angleScore(decision.metrics.hipAngle.abs(), 12);
    final rotation = (100 * (1 - decision.metrics.bodyRotation.clamp(0.0, 1.0)))
        .round()
        .clamp(0, 100);
    final hands = (100 * (1 - min(decision.metrics.handAsymmetry / 0.30, 1)))
        .round()
        .clamp(0, 100);
    return ((shoulder * 0.30) +
            (head * 0.20) +
            (hip * 0.20) +
            (rotation * 0.20) +
            (hands * 0.10))
        .round()
        .clamp(0, 100);
  }

  static int _faceDirectionScore(FaceAnalysisResult? face) {
    final primaryFace = face?.primaryFace;
    if (primaryFace == null) return 0;
    final yaw = _angleScore((primaryFace.yaw ?? 0).abs(), 18);
    final pitch = _angleScore((primaryFace.pitch ?? 0).abs(), 16);
    final roll = _angleScore((primaryFace.roll ?? 0).abs(), 12);
    final eyes = _eyeScore(primaryFace);
    return ((yaw * 0.35) + (pitch * 0.25) + (roll * 0.20) + (eyes * 0.20))
        .round()
        .clamp(0, 100);
  }

  static int _framingScore(CompositionAnalysis composition) {
    final center = (100 * (1 - composition.centeringOffset)).round().clamp(
      0,
      100,
    );
    final headroom = _ratioWindowScore(composition.headroomRatio, 0.06, 0.18);
    final size = _ratioWindowScore(composition.subjectSizeRatio, 0.34, 0.72);
    final thirds = composition.ruleOfThirdsAligned ? 100 : 72;
    return ((center * 0.35) +
            (headroom * 0.25) +
            (size * 0.30) +
            (thirds * 0.10))
        .round()
        .clamp(0, 100);
  }

  static int _eyeScore(FaceDetectionValue face) {
    final values = [
      face.leftEyeOpenProbability,
      face.rightEyeOpenProbability,
    ].whereType<double>().toList(growable: false);
    if (values.isEmpty) return 75;
    return (values.reduce((a, b) => a + b) / values.length * 100).round().clamp(
      0,
      100,
    );
  }

  static int _ratioWindowScore(double value, double minValue, double maxValue) {
    if (value >= minValue && value <= maxValue) return 100;
    if (value < minValue) {
      return (value / minValue * 100).round().clamp(0, 100);
    }
    final tolerance = max(0.001, maxValue - minValue);
    return (100 * (1 - ((value - maxValue) / tolerance).clamp(0.0, 1.0)))
        .round()
        .clamp(0, 100);
  }

  static int _angleScore(double angle, double tolerance) {
    return (100 * (1 - (angle / tolerance).clamp(0.0, 1.0))).round().clamp(
      0,
      100,
    );
  }
}
