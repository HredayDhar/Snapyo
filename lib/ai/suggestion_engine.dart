import 'dart:ui';

import 'package:snapyo/ai/camera_coach.dart';
import 'package:snapyo/ai/coach_mode.dart';
import 'package:snapyo/ai/composition_analyzer.dart';
import 'package:snapyo/ai/face_service.dart';
import 'package:snapyo/ai/mediapipe_service.dart';
import 'package:snapyo/ai/movenet_classifier.dart';
import 'package:snapyo/ai/pose_decision_engine.dart';
import 'package:snapyo/ai/pose_score_engine.dart';
import 'package:snapyo/ai/scene_service.dart';
import 'package:snapyo/ai/scoring_engine.dart';
import 'package:snapyo/ai/subject_service.dart';

class AiSuggestionResult {
  final int score;
  final List<String> suggestions;
  final int compositionScore;
  final Map<String, int> scoreBreakdown;
  final List<String> framingSuggestions;
  final String scene;
  final String subjectGroup;

  const AiSuggestionResult({
    required this.score,
    required this.suggestions,
    required this.compositionScore,
    required this.scoreBreakdown,
    required this.framingSuggestions,
    required this.scene,
    required this.subjectGroup,
  });

  Map<String, Object?> toJson() {
    return {
      'score': score,
      'suggestions': suggestions,
      'compositionScore': compositionScore,
      'framingSuggestions': framingSuggestions,
      'scoreBreakdown': scoreBreakdown,
      'scene': scene,
      'subjectGroup': subjectGroup,
    };
  }
}

class AiFrameAnalysis {
  final MediaPipePoseResult? pose;
  final FaceAnalysisResult? face;
  final SceneClassification scene;
  final SubjectAnalysis subject;
  final CompositionAnalysis composition;
  final AiScoreResult score;
  final PoseDecisionResult decision;
  final PoseClassificationResult? poseClassification;
  final CameraCoachAnalysis coach;
  final AiSuggestionResult suggestionResult;
  final Size frameSize;
  final int lightingQuality;
  final DateTime timestamp;

  const AiFrameAnalysis({
    required this.pose,
    required this.face,
    required this.scene,
    required this.subject,
    required this.composition,
    required this.score,
    required this.decision,
    required this.poseClassification,
    required this.coach,
    required this.suggestionResult,
    required this.frameSize,
    required this.lightingQuality,
    required this.timestamp,
  });

  Map<String, Object?> toJson() {
    return {
      'score': suggestionResult.score,
      'suggestions': suggestionResult.suggestions,
      'scene': scene.toJson(),
      'subject': subject.toJson(),
      'composition': composition.toJson(),
      'decision': decision.toJson(),
      'coach': coach.toJson(),
      'poseLandmarks': pose?.toJson(),
      'poseClassification': poseClassification?.toJson(),
      'face': face?.faces.map((value) => value.toJson()).toList(),
      'scoreBreakdown': score.breakdown,
      'lightingQuality': lightingQuality,
      'timestamp': timestamp.toIso8601String(),
    };
  }
}

class SuggestionEngine {
  const SuggestionEngine._();

  static AiFrameAnalysis analyze({
    required MediaPipePoseResult? pose,
    required FaceAnalysisResult? face,
    required SceneClassification scene,
    required SubjectAnalysis subject,
    required PoseClassificationResult? poseClassification,
    required Size frameSize,
    required int lightingQuality,
    required bool poseStable,
    required CoachMode mode,
  }) {
    final composition = CompositionAnalyzer.analyze(
      pose: pose,
      face: face,
      frameSize: frameSize,
    );
    final decision = PoseDecisionEngine.analyze(
      pose: pose,
      face: face,
      composition: composition,
      frameSize: frameSize,
      mode: mode,
    );
    final score = PoseScoreEngine.score(
      pose: pose,
      face: face,
      composition: composition,
      decision: decision,
      frameSize: frameSize,
      poseStable: poseStable,
    );
    final coach = CameraCoach.analyze(
      pose: pose,
      face: face,
      composition: composition,
      score: score,
      frameSize: frameSize,
      poseStable: poseStable,
    );
    final suggestions = _suggestions(
      pose: pose,
      face: face,
      scene: scene,
      subject: subject,
      composition: composition,
      score: score,
      poseClassification: poseClassification,
      lightingQuality: lightingQuality,
      coach: coach,
      decision: decision,
    );

    final suggestionResult = AiSuggestionResult(
      score: score.score,
      suggestions: suggestions,
      compositionScore: composition.score,
      scoreBreakdown: score.breakdown,
      framingSuggestions: composition.suggestions,
      scene: scene.scene.name,
      subjectGroup: subject.groupType.name,
    );

    return AiFrameAnalysis(
      pose: pose,
      face: face,
      scene: scene,
      subject: subject,
      composition: composition,
      score: score,
      decision: decision,
      poseClassification: poseClassification,
      coach: coach,
      suggestionResult: suggestionResult,
      frameSize: frameSize,
      lightingQuality: lightingQuality,
      timestamp: DateTime.now(),
    );
  }

  static List<String> _suggestions({
    required MediaPipePoseResult? pose,
    required FaceAnalysisResult? face,
    required SceneClassification scene,
    required SubjectAnalysis subject,
    required CompositionAnalysis composition,
    required AiScoreResult score,
    required PoseClassificationResult? poseClassification,
    required int lightingQuality,
    required CameraCoachAnalysis coach,
    required PoseDecisionResult decision,
  }) {
    final suggestions = <String>[...decision.suggestions];
    final primaryFace = face?.primaryFace;

    if (poseClassification?.label == PoseClassLabel.badPose) {
      suggestions.addAll(_badPoseSuggestions(pose));
    } else if (poseClassification?.label == PoseClassLabel.goodPose &&
        (poseClassification?.confidence ?? 0) >= 0.6) {
      suggestions.add('Perfect pose');
    }

    if (primaryFace == null) {
      suggestions.add('Look at camera');
    } else {
      final yaw = primaryFace.yaw ?? 0;
      final pitch = primaryFace.pitch ?? 0;
      final smile = primaryFace.smileProbability;
      final leftEye = primaryFace.leftEyeOpenProbability;
      final rightEye = primaryFace.rightEyeOpenProbability;

      if (yaw > 12) {
        suggestions.add('Turn head left');
      } else if (yaw < -12) {
        suggestions.add('Turn head right');
      }
      if (pitch.abs() > 14) {
        suggestions.add('Look at camera');
      }
      if ((leftEye != null && leftEye < 0.45) ||
          (rightEye != null && rightEye < 0.45)) {
        suggestions.add('Look at camera');
      }
      if (smile != null && smile < 0.35) {
        suggestions.add('Smile naturally');
      }
    }

    suggestions.addAll(composition.suggestions);
    suggestions.addAll(_sceneSuggestions(scene));
    suggestions.addAll(_subjectSuggestions(subject));

    if (lightingQuality < 55) {
      suggestions.add('Move closer to light source');
    }

    final shoulderScore = score.breakdown['shoulderAlignment'] ?? 100;
    if (shoulderScore < 70) {
      suggestions.add('Straighten your posture');
    }

    final postureScore = score.breakdown['bodyPosture'] ?? 100;
    if (postureScore < 70 && pose?.hasPose == true) {
      suggestions.add('Straighten posture');
    }

    return _dedupe(suggestions).take(3).toList(growable: false);
  }

  static List<String> _badPoseSuggestions(MediaPipePoseResult? pose) {
    final leftShoulder = pose?.leftShoulder;
    final rightShoulder = pose?.rightShoulder;
    final leftHip = pose?.leftHip;
    final rightHip = pose?.rightHip;
    if (leftShoulder == null ||
        rightShoulder == null ||
        leftHip == null ||
        rightHip == null) {
      return const ['Straighten your posture', 'Move closer'];
    }

    final shoulderMidX = (leftShoulder.x + rightShoulder.x) / 2;
    final hipMidX = (leftHip.x + rightHip.x) / 2;
    final lean = shoulderMidX - hipMidX;
    final shoulderTilt = (leftShoulder.y - rightShoulder.y).abs();

    return [
      if (shoulderTilt > 0.06) 'Level your shoulders',
      if (lean > 0.08) 'Turn slightly left',
      if (lean < -0.08) 'Turn slightly right',
      'Straighten your posture',
      'Raise camera slightly',
    ];
  }

  static List<String> _dedupe(List<String> suggestions) {
    final seen = <String>{};
    return suggestions.where(seen.add).toList(growable: false);
  }

  static List<String> _sceneSuggestions(SceneClassification scene) {
    if (!scene.modelAvailable || scene.confidence < 0.35) {
      return const [];
    }

    switch (scene.scene) {
      case SceneType.beach:
        return const ['Turn toward sunlight'];
      case SceneType.indoor:
        return const ['Move closer to light source'];
      case SceneType.street:
        return const ['Use background depth'];
      case SceneType.mountain:
        return const ['Keep horizon level'];
      case SceneType.forest:
        return const ['Find open light'];
      case SceneType.outdoor:
        return const ['Check background clutter'];
    }
  }

  static List<String> _subjectSuggestions(SubjectAnalysis subject) {
    switch (subject.groupType) {
      case SubjectGroupType.group:
      case SubjectGroupType.crowd:
        return const ['Make everyone visible', 'Step back for better framing'];
      case SubjectGroupType.none:
      case SubjectGroupType.single:
        return const [];
    }
  }
}
