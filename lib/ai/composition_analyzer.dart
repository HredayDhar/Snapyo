import 'dart:math';
import 'dart:ui';

import 'package:snapyo/ai/face_service.dart';
import 'package:snapyo/ai/mediapipe_service.dart';

class CompositionAnalysis {
  final int score;
  final bool ruleOfThirdsAligned;
  final double centeringOffset;
  final double headroomRatio;
  final double subjectSizeRatio;
  final Rect? subjectBounds;
  final List<String> suggestions;

  const CompositionAnalysis({
    required this.score,
    required this.ruleOfThirdsAligned,
    required this.centeringOffset,
    required this.headroomRatio,
    required this.subjectSizeRatio,
    required this.subjectBounds,
    required this.suggestions,
  });

  factory CompositionAnalysis.empty() {
    return const CompositionAnalysis(
      score: 0,
      ruleOfThirdsAligned: false,
      centeringOffset: 1,
      headroomRatio: 0,
      subjectSizeRatio: 0,
      subjectBounds: null,
      suggestions: ['Look at camera'],
    );
  }

  Map<String, Object?> toJson() {
    return {
      'score': score,
      'ruleOfThirdsAligned': ruleOfThirdsAligned,
      'centeringOffset': centeringOffset,
      'headroomRatio': headroomRatio,
      'subjectSizeRatio': subjectSizeRatio,
      'subjectBounds': subjectBounds == null
          ? null
          : {
              'left': subjectBounds!.left,
              'top': subjectBounds!.top,
              'right': subjectBounds!.right,
              'bottom': subjectBounds!.bottom,
              'width': subjectBounds!.width,
              'height': subjectBounds!.height,
            },
      'suggestions': suggestions,
    };
  }
}

class CompositionAnalyzer {
  const CompositionAnalyzer._();

  static CompositionAnalysis analyze({
    required MediaPipePoseResult? pose,
    required FaceAnalysisResult? face,
    required Size frameSize,
  }) {
    final bounds = _subjectBounds(pose: pose, face: face);
    if (bounds == null || frameSize.isEmpty) {
      return CompositionAnalysis.empty();
    }

    final subjectCenter = bounds.center;
    final frameCenter = Offset(frameSize.width / 2, frameSize.height / 2);
    final centeringOffset = _normalizedDistance(
      subjectCenter,
      frameCenter,
      frameSize,
    );
    final thirdsAligned = _isNearRuleOfThirds(subjectCenter, frameSize);
    final headroomRatio = (bounds.top / frameSize.height).clamp(0.0, 1.0);
    final subjectSizeRatio = (bounds.height / frameSize.height).clamp(0.0, 1.0);

    final suggestions = <String>[];
    if (subjectSizeRatio < 0.28) {
      suggestions.add('Move closer');
    } else if (subjectSizeRatio > 0.82) {
      suggestions.add('Move back');
    }

    if (subjectCenter.dy > frameSize.height * 0.58 || headroomRatio > 0.20) {
      suggestions.add('Raise camera slightly');
    } else if (subjectCenter.dy < frameSize.height * 0.42 ||
        headroomRatio < 0.05) {
      suggestions.add('Lower camera slightly');
    }

    if (centeringOffset > 0.22) {
      suggestions.add('Center subject');
    }
    if (!thirdsAligned && centeringOffset > 0.12) {
      suggestions.add('Place subject near a third line');
    }

    final score =
        (35 * (1 - centeringOffset).clamp(0.0, 1.0) +
                25 * _headroomScore(headroomRatio) +
                25 * _subjectSizeScore(subjectSizeRatio) +
                (thirdsAligned ? 15 : 8))
            .round()
            .clamp(0, 100);

    return CompositionAnalysis(
      score: score,
      ruleOfThirdsAligned: thirdsAligned,
      centeringOffset: centeringOffset,
      headroomRatio: headroomRatio,
      subjectSizeRatio: subjectSizeRatio,
      subjectBounds: bounds,
      suggestions: suggestions,
    );
  }

  static Rect? _subjectBounds({
    required MediaPipePoseResult? pose,
    required FaceAnalysisResult? face,
  }) {
    final faceBox = face?.primaryFace?.boundingBox;
    final poseBox = _poseBounds(pose);

    if (poseBox != null && faceBox != null) {
      return Rect.fromLTRB(
        min(poseBox.left, faceBox.left),
        min(poseBox.top, faceBox.top),
        max(poseBox.right, faceBox.right),
        max(poseBox.bottom, faceBox.bottom),
      );
    }

    return poseBox ?? faceBox;
  }

  static Rect? _poseBounds(MediaPipePoseResult? pose) {
    final imageSize = pose?.imageSize;
    final landmarks = pose?.landmarks.values
        .where((landmark) => landmark.visibility > 0.45)
        .toList(growable: false);
    if (landmarks == null ||
        landmarks.isEmpty ||
        imageSize == null ||
        imageSize.isEmpty) {
      return null;
    }

    var left = double.infinity;
    var top = double.infinity;
    var right = 0.0;
    var bottom = 0.0;

    for (final landmark in landmarks) {
      final x = landmark.x * imageSize.width;
      final y = landmark.y * imageSize.height;
      left = min(left, x);
      top = min(top, y);
      right = max(right, x);
      bottom = max(bottom, y);
    }

    return Rect.fromLTRB(left, top, right, bottom);
  }

  static bool _isNearRuleOfThirds(Offset point, Size frameSize) {
    final intersections = [
      Offset(frameSize.width / 3, frameSize.height / 3),
      Offset(frameSize.width * 2 / 3, frameSize.height / 3),
      Offset(frameSize.width / 3, frameSize.height * 2 / 3),
      Offset(frameSize.width * 2 / 3, frameSize.height * 2 / 3),
    ];
    final nearest = intersections
        .map((third) => _normalizedDistance(point, third, frameSize))
        .reduce(min);
    return nearest < 0.18;
  }

  static double _normalizedDistance(Offset a, Offset b, Size frameSize) {
    final dx = (a.dx - b.dx) / (frameSize.width / 2);
    final dy = (a.dy - b.dy) / (frameSize.height / 2);
    return sqrt(dx * dx + dy * dy).clamp(0.0, 1.0);
  }

  static double _headroomScore(double ratio) {
    if (ratio >= 0.06 && ratio <= 0.18) return 1;
    if (ratio < 0.06) return (ratio / 0.06).clamp(0.0, 1.0);
    return (1 - ((ratio - 0.18) / 0.22)).clamp(0.0, 1.0);
  }

  static double _subjectSizeScore(double ratio) {
    if (ratio >= 0.34 && ratio <= 0.72) return 1;
    if (ratio < 0.34) return (ratio / 0.34).clamp(0.0, 1.0);
    return (1 - ((ratio - 0.72) / 0.25)).clamp(0.0, 1.0);
  }
}
