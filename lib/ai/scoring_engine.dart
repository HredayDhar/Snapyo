import 'dart:math';
import 'dart:ui';

import 'package:snapyo/ai/composition_analyzer.dart';
import 'package:snapyo/ai/face_service.dart';
import 'package:snapyo/ai/mediapipe_service.dart';
import 'package:snapyo/ai/movenet_classifier.dart';

class AiScoreResult {
  final int score;
  final Map<String, int> breakdown;

  const AiScoreResult({required this.score, required this.breakdown});

  Map<String, Object?> toJson() {
    return {'score': score, 'breakdown': breakdown};
  }
}

class ScoringEngine {
  const ScoringEngine._();

  static AiScoreResult score({
    required MediaPipePoseResult? pose,
    required FaceAnalysisResult? face,
    required PoseClassificationResult? poseClassification,
    required CompositionAnalysis composition,
    required Size frameSize,
    required int lightingQuality,
  }) {
    final faceValue = face?.primaryFace;
    final primaryPose = pose;
    final shoulderAlignment = _shoulderAlignment(primaryPose);
    final bodyPosture = _bodyPosture(primaryPose);
    final faceCentered = composition.centeringOffset <= 0.22 ? 100 : 0;
    final poseAlignment = _poseAlignmentFromClass(
      poseClassification,
      shoulderAlignment: shoulderAlignment,
      bodyPosture: bodyPosture,
    );
    final framing = _framing(composition);
    final breakdown = <String, int>{
      'faceVisibility': _faceVisibility(faceValue, frameSize),
      'eyeOpenness': _eyeOpenness(faceValue),
      'headAlignment': _headAlignment(faceValue),
      'shoulderAlignment': shoulderAlignment,
      'bodyPosture': bodyPosture,
      'subjectCentering': (composition.score * 0.7).round().clamp(0, 100),
      'faceCentered': faceCentered,
      'lightingQuality': lightingQuality,
      'poseAlignment': poseAlignment,
      'framing': framing,
      'poseClass': poseClassification == null
          ? 0
          : (poseClassification.confidence * 100).round(),
    };

    var score = 100;
    if (faceCentered < 70) score -= 15;
    if (lightingQuality < 55) score -= 20;
    if (poseAlignment < 70) score -= 15;
    if (framing < 70) score -= 10;
    if (breakdown['headAlignment']! < 70) score -= 10;
    if (breakdown['eyeOpenness']! < 55) score -= 8;

    return AiScoreResult(score: score.clamp(0, 100), breakdown: breakdown);
  }

  static int _faceVisibility(FaceDetectionValue? face, Size frameSize) {
    if (face == null || frameSize.isEmpty) return 0;
    final areaRatio =
        (face.boundingBox.width * face.boundingBox.height) /
        (frameSize.width * frameSize.height);
    if (areaRatio <= 0) return 0;
    return (60 + min(areaRatio / 0.12, 1) * 40).round().clamp(0, 100);
  }

  static int _eyeOpenness(FaceDetectionValue? face) {
    if (face == null) return 0;
    final left = face.leftEyeOpenProbability;
    final right = face.rightEyeOpenProbability;
    if (left == null && right == null) return 65;
    final values = [left, right].whereType<double>().toList(growable: false);
    final average = values.reduce((a, b) => a + b) / values.length;
    return (average * 100).round().clamp(0, 100);
  }

  static int _headAlignment(FaceDetectionValue? face) {
    if (face == null) return 0;
    final yaw = (face.yaw ?? 0).abs();
    final pitch = (face.pitch ?? 0).abs();
    final roll = (face.roll ?? 0).abs();
    final yawScore = _angleScore(yaw, 22);
    final pitchScore = _angleScore(pitch, 18);
    final rollScore = _angleScore(roll, 14);
    return ((yawScore + pitchScore + rollScore) / 3).round().clamp(0, 100);
  }

  static int _shoulderAlignment(MediaPipePoseResult? pose) {
    final left = pose?.leftShoulder;
    final right = pose?.rightShoulder;
    if (left == null || right == null) return 0;
    if (left.visibility < 0.45 || right.visibility < 0.45) return 0;
    final width = (left.x - right.x).abs();
    if (width < 0.01) return 0;
    final verticalDelta = (left.y - right.y).abs();
    return (100 * (1 - (verticalDelta / (width * 0.28)).clamp(0.0, 1.0)))
        .round()
        .clamp(0, 100);
  }

  static int _bodyPosture(MediaPipePoseResult? pose) {
    final leftShoulder = pose?.leftShoulder;
    final rightShoulder = pose?.rightShoulder;
    final leftHip = pose?.leftHip;
    final rightHip = pose?.rightHip;
    if (leftShoulder == null ||
        rightShoulder == null ||
        leftHip == null ||
        rightHip == null) {
      return 0;
    }
    if (leftShoulder.visibility < 0.45 ||
        rightShoulder.visibility < 0.45 ||
        leftHip.visibility < 0.45 ||
        rightHip.visibility < 0.45) {
      return 0;
    }

    final shoulderMid = Offset(
      (leftShoulder.x + rightShoulder.x) / 2,
      (leftShoulder.y + rightShoulder.y) / 2,
    );
    final hipMid = Offset(
      (leftHip.x + rightHip.x) / 2,
      (leftHip.y + rightHip.y) / 2,
    );
    final torsoHeight = (hipMid.dy - shoulderMid.dy).abs();
    if (torsoHeight < 0.01) return 0;
    final lean = (shoulderMid.dx - hipMid.dx).abs() / torsoHeight;
    return (100 * (1 - (lean / 0.32).clamp(0.0, 1.0))).round().clamp(0, 100);
  }

  static int _poseAlignmentFromClass(
    PoseClassificationResult? classification, {
    required int shoulderAlignment,
    required int bodyPosture,
  }) {
    if (classification == null) return min(shoulderAlignment, bodyPosture);
    switch (classification.label) {
      case PoseClassLabel.goodPose:
        return max(shoulderAlignment, bodyPosture).clamp(0, 100);
      case PoseClassLabel.badPose:
        return 20;
      case PoseClassLabel.selfiePose:
        return 55;
      case PoseClassLabel.fashionPose:
        return 75;
      case PoseClassLabel.professionalPose:
        return 90;
      case PoseClassLabel.gymPose:
        return 70;
    }
  }

  static int _framing(CompositionAnalysis composition) {
    final size = composition.subjectSizeRatio;
    if (size >= 0.28 && size <= 0.82) return 100;
    if (size < 0.28) return (size / 0.28 * 100).round().clamp(0, 100);
    return (100 * (1 - ((size - 0.82) / 0.18).clamp(0.0, 1.0))).round().clamp(
      0,
      100,
    );
  }

  static int _angleScore(double angle, double tolerance) {
    return (100 * (1 - (angle / tolerance).clamp(0.0, 1.0))).round().clamp(
      0,
      100,
    );
  }
}
