import 'dart:math' as math;
import 'dart:ui';

import 'package:snapyo/ai/composition_analyzer.dart';
import 'package:snapyo/ai/face_service.dart';
import 'package:snapyo/ai/mediapipe_service.dart';
import 'package:snapyo/ai/scoring_engine.dart';

enum CoachGuideType {
  moveLeft,
  moveRight,
  moveUp,
  moveDown,
  headUp,
  headDown,
  rotateLeft,
  rotateRight,
  levelHead,
  levelShoulders,
  framing,
}

class CoachSuggestion {
  final String text;
  final int priority;
  final CoachGuideType? guideType;

  const CoachSuggestion({
    required this.text,
    required this.priority,
    this.guideType,
  });

  Map<String, Object?> toJson() {
    return {'text': text, 'priority': priority, 'guideType': guideType?.name};
  }
}

class CoachVisualGuide {
  final CoachGuideType type;
  final Rect? targetRect;
  final Offset? targetPoint;
  final String label;

  const CoachVisualGuide({
    required this.type,
    required this.label,
    this.targetRect,
    this.targetPoint,
  });

  Map<String, Object?> toJson() {
    return {
      'type': type.name,
      'label': label,
      'targetRect': targetRect == null
          ? null
          : {
              'left': targetRect!.left,
              'top': targetRect!.top,
              'right': targetRect!.right,
              'bottom': targetRect!.bottom,
            },
      'targetPoint': targetPoint == null
          ? null
          : {'x': targetPoint!.dx, 'y': targetPoint!.dy},
    };
  }
}

class PoseCoachMetrics {
  final double headTilt;
  final double chinPitch;
  final double faceYaw;
  final double shoulderTilt;
  final double hipTilt;
  final double bodyRotation;
  final double armSymmetry;
  final double centeringOffset;
  final double subjectSizeRatio;
  final double headroomRatio;

  const PoseCoachMetrics({
    required this.headTilt,
    required this.chinPitch,
    required this.faceYaw,
    required this.shoulderTilt,
    required this.hipTilt,
    required this.bodyRotation,
    required this.armSymmetry,
    required this.centeringOffset,
    required this.subjectSizeRatio,
    required this.headroomRatio,
  });

  Map<String, Object?> toJson() {
    return {
      'headTilt': headTilt,
      'chinPitch': chinPitch,
      'faceYaw': faceYaw,
      'shoulderTilt': shoulderTilt,
      'hipTilt': hipTilt,
      'bodyRotation': bodyRotation,
      'armSymmetry': armSymmetry,
      'centeringOffset': centeringOffset,
      'subjectSizeRatio': subjectSizeRatio,
      'headroomRatio': headroomRatio,
    };
  }
}

class CameraCoachAnalysis {
  final PoseCoachMetrics metrics;
  final List<CoachSuggestion> suggestions;
  final List<CoachVisualGuide> visualGuides;
  final bool faceVisible;
  final bool eyesOpen;
  final bool subjectCentered;
  final bool poseStable;
  final bool autoCaptureCandidate;

  const CameraCoachAnalysis({
    required this.metrics,
    required this.suggestions,
    required this.visualGuides,
    required this.faceVisible,
    required this.eyesOpen,
    required this.subjectCentered,
    required this.poseStable,
    required this.autoCaptureCandidate,
  });

  List<String> get suggestionTexts {
    return suggestions.map((value) => value.text).toList(growable: false);
  }

  Map<String, Object?> toJson() {
    return {
      'metrics': metrics.toJson(),
      'suggestions': suggestions.map((value) => value.toJson()).toList(),
      'visualGuides': visualGuides.map((value) => value.toJson()).toList(),
      'faceVisible': faceVisible,
      'eyesOpen': eyesOpen,
      'subjectCentered': subjectCentered,
      'poseStable': poseStable,
      'autoCaptureCandidate': autoCaptureCandidate,
    };
  }
}

class CameraCoach {
  const CameraCoach._();

  static CameraCoachAnalysis analyze({
    required MediaPipePoseResult? pose,
    required FaceAnalysisResult? face,
    required CompositionAnalysis composition,
    required AiScoreResult score,
    required Size frameSize,
    required bool poseStable,
  }) {
    final primaryFace = face?.primaryFace;
    final faceVisible = primaryFace != null;
    final leftEyeOpen = primaryFace?.leftEyeOpenProbability ?? 1;
    final rightEyeOpen = primaryFace?.rightEyeOpenProbability ?? 1;
    final eyesOpen = faceVisible && leftEyeOpen > 0.45 && rightEyeOpen > 0.45;
    final subjectCentered = composition.centeringOffset <= 0.18;

    final metrics = PoseCoachMetrics(
      headTilt: (primaryFace?.roll ?? _headTiltFromPose(pose)).abs(),
      chinPitch: primaryFace?.pitch ?? 0,
      faceYaw: primaryFace?.yaw ?? 0,
      shoulderTilt: _landmarkTilt(pose?.leftShoulder, pose?.rightShoulder),
      hipTilt: _landmarkTilt(pose?.leftHip, pose?.rightHip),
      bodyRotation: _bodyRotation(pose, primaryFace),
      armSymmetry: _armSymmetry(pose),
      centeringOffset: composition.centeringOffset,
      subjectSizeRatio: composition.subjectSizeRatio,
      headroomRatio: composition.headroomRatio,
    );

    final candidates = <CoachSuggestion>[
      ..._faceSuggestions(metrics, faceVisible, eyesOpen),
      ..._poseSuggestions(metrics, pose),
      ..._compositionSuggestions(composition, frameSize),
    ];

    final suggestions = _prioritize(candidates);
    final visualGuides = _visualGuides(
      suggestions: suggestions,
      pose: pose,
      composition: composition,
      frameSize: frameSize,
    );

    return CameraCoachAnalysis(
      metrics: metrics,
      suggestions: suggestions,
      visualGuides: visualGuides,
      faceVisible: faceVisible,
      eyesOpen: eyesOpen,
      subjectCentered: subjectCentered,
      poseStable: poseStable,
      autoCaptureCandidate:
          score.score > 90 &&
          faceVisible &&
          eyesOpen &&
          subjectCentered &&
          poseStable &&
          metrics.shoulderTilt < 0.06 &&
          metrics.hipTilt < 0.07 &&
          metrics.faceYaw.abs() < 9 &&
          metrics.chinPitch.abs() < 12,
    );
  }

  static List<CoachSuggestion> _faceSuggestions(
    PoseCoachMetrics metrics,
    bool faceVisible,
    bool eyesOpen,
  ) {
    if (!faceVisible) {
      return const [
        CoachSuggestion(
          text: 'Face the camera',
          priority: 100,
          guideType: CoachGuideType.framing,
        ),
      ];
    }

    return [
      if (!eyesOpen)
        const CoachSuggestion(
          text: 'Open your eyes',
          priority: 95,
          guideType: CoachGuideType.framing,
        ),
      if (metrics.chinPitch > 13)
        const CoachSuggestion(
          text: 'Lower your chin',
          priority: 92,
          guideType: CoachGuideType.headDown,
        ),
      if (metrics.chinPitch < -13)
        const CoachSuggestion(
          text: 'Raise your chin',
          priority: 92,
          guideType: CoachGuideType.headUp,
        ),
      if (metrics.faceYaw > 12)
        const CoachSuggestion(
          text: 'Turn slightly left',
          priority: 90,
          guideType: CoachGuideType.rotateLeft,
        ),
      if (metrics.faceYaw < -12)
        const CoachSuggestion(
          text: 'Turn slightly right',
          priority: 90,
          guideType: CoachGuideType.rotateRight,
        ),
      if (metrics.headTilt > 12)
        const CoachSuggestion(
          text: 'Level your head',
          priority: 84,
          guideType: CoachGuideType.levelHead,
        ),
    ];
  }

  static List<CoachSuggestion> _poseSuggestions(
    PoseCoachMetrics metrics,
    MediaPipePoseResult? pose,
  ) {
    if (pose?.hasPose != true) {
      return const [];
    }

    return [
      if (metrics.shoulderTilt > 0.07)
        const CoachSuggestion(
          text: 'Straighten shoulders',
          priority: 88,
          guideType: CoachGuideType.levelShoulders,
        ),
      if (metrics.hipTilt > 0.08)
        const CoachSuggestion(
          text: 'Level your hips',
          priority: 72,
          guideType: CoachGuideType.levelShoulders,
        ),
      if (metrics.bodyRotation > 0.16)
        const CoachSuggestion(
          text: 'Face the camera',
          priority: 82,
          guideType: CoachGuideType.framing,
        ),
      if (metrics.armSymmetry > 0.24)
        const CoachSuggestion(
          text: 'Balance your arms',
          priority: 55,
          guideType: CoachGuideType.framing,
        ),
    ];
  }

  static List<CoachSuggestion> _compositionSuggestions(
    CompositionAnalysis composition,
    Size frameSize,
  ) {
    final bounds = composition.subjectBounds;
    if (bounds == null || frameSize.isEmpty) {
      return const [
        CoachSuggestion(
          text: 'Face the camera',
          priority: 96,
          guideType: CoachGuideType.framing,
        ),
      ];
    }

    final center = bounds.center;
    final dx = (center.dx - frameSize.width / 2) / frameSize.width;
    final dy = (center.dy - frameSize.height / 2) / frameSize.height;

    return [
      if (dx > 0.08)
        const CoachSuggestion(
          text: 'Move left',
          priority: 86,
          guideType: CoachGuideType.moveLeft,
        ),
      if (dx < -0.08)
        const CoachSuggestion(
          text: 'Move right',
          priority: 86,
          guideType: CoachGuideType.moveRight,
        ),
      if (composition.subjectSizeRatio < 0.30)
        const CoachSuggestion(
          text: 'Move closer',
          priority: 83,
          guideType: CoachGuideType.framing,
        ),
      if (composition.subjectSizeRatio > 0.78)
        const CoachSuggestion(
          text: 'Step back',
          priority: 83,
          guideType: CoachGuideType.framing,
        ),
      if (composition.headroomRatio > 0.20 || dy > 0.10)
        const CoachSuggestion(
          text: 'Raise camera',
          priority: 78,
          guideType: CoachGuideType.moveUp,
        ),
      if (composition.headroomRatio < 0.05 || dy < -0.12)
        const CoachSuggestion(
          text: 'Lower camera',
          priority: 78,
          guideType: CoachGuideType.moveDown,
        ),
    ];
  }

  static List<CoachSuggestion> _prioritize(List<CoachSuggestion> suggestions) {
    final byText = <String, CoachSuggestion>{};
    for (final suggestion in suggestions) {
      final previous = byText[suggestion.text];
      if (previous == null || previous.priority < suggestion.priority) {
        byText[suggestion.text] = suggestion;
      }
    }
    final ranked = byText.values.toList(growable: false)
      ..sort((a, b) => b.priority.compareTo(a.priority));
    return ranked.take(3).toList(growable: false);
  }

  static List<CoachVisualGuide> _visualGuides({
    required List<CoachSuggestion> suggestions,
    required MediaPipePoseResult? pose,
    required CompositionAnalysis composition,
    required Size frameSize,
  }) {
    final headPoint = _headPoint(pose, frameSize);
    final guides = <CoachVisualGuide>[];
    for (final suggestion in suggestions) {
      final type = suggestion.guideType;
      if (type == null) continue;
      guides.add(
        CoachVisualGuide(
          type: type,
          label: suggestion.text,
          targetPoint: switch (type) {
            CoachGuideType.headUp || CoachGuideType.headDown => headPoint,
            _ => composition.subjectBounds?.center,
          },
          targetRect: composition.subjectBounds,
        ),
      );
    }
    if (composition.subjectBounds != null) {
      guides.add(
        CoachVisualGuide(
          type: CoachGuideType.framing,
          label: 'Framing',
          targetRect: composition.subjectBounds,
        ),
      );
    }
    return guides.take(4).toList(growable: false);
  }

  static Offset? _headPoint(MediaPipePoseResult? pose, Size frameSize) {
    final nose = pose?.nose;
    if (nose == null || frameSize.isEmpty) return null;
    return Offset(nose.x * frameSize.width, nose.y * frameSize.height);
  }

  static double _headTiltFromPose(MediaPipePoseResult? pose) {
    final leftEye = pose?.leftEye;
    final rightEye = pose?.rightEye;
    if (!_visible(leftEye) || !_visible(rightEye)) return 0;
    final angle = math.atan2(leftEye!.y - rightEye!.y, leftEye.x - rightEye.x);
    final normalized = (angle.abs() - math.pi).abs();
    return normalized * 180 / math.pi;
  }

  static double _landmarkTilt(PoseLandmarkData? left, PoseLandmarkData? right) {
    if (!_visible(left) || !_visible(right)) return 1;
    final width = (left!.x - right!.x).abs().clamp(0.001, 1.0);
    return ((left.y - right.y).abs() / width).clamp(0.0, 1.0);
  }

  static double _bodyRotation(
    MediaPipePoseResult? pose,
    FaceDetectionValue? face,
  ) {
    final faceYaw = ((face?.yaw ?? 0).abs() / 45).clamp(0.0, 1.0);
    final leftShoulder = pose?.leftShoulder;
    final rightShoulder = pose?.rightShoulder;
    if (!_visible(leftShoulder) || !_visible(rightShoulder)) return faceYaw;
    final shoulderDepth = (leftShoulder!.z - rightShoulder!.z).abs();
    return math.max(faceYaw, shoulderDepth.clamp(0.0, 1.0));
  }

  static double _armSymmetry(MediaPipePoseResult? pose) {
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
