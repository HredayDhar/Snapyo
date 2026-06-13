/// Quality metrics for selfie analysis - scores individual selfie frames.

import 'package:snapyo/ai/suggestion_engine.dart';

/// Individual frame selfie quality score
class SelfiFrameQuality {
  final String frameId;
  final int faceScore; // 0-100: centered, size, tilt, expression
  final int poseScore; // 0-100: shoulder alignment, head posture
  final int lightingScore; // 0-100: brightness, white balance
  final int sharpnessScore; // 0-100: blur detection, clarity
  final int finalScore; // 0-100: weighted combination

  final double faceCenteredness; // 0-1: how centered face is
  final double faceSize; // 0-1: face area % in frame
  final double headTilt; // 0-90: degrees from vertical
  final double eyeOpenProbability; // 0-1
  final double smileProbability; // 0-1

  final double shoulderAlignment; // 0-1: how level shoulders are
  final double headPostureQuality; // 0-1: good posture

  final double brightness; // 0-1: image brightness
  final double noiseLevel; // 0-1: noise detected

  final double blurDetection; // 0-1: motion/focus blur
  final double sharpness; // 0-1: image sharpness

  final List<String> issues; // Issues detected
  final List<String> strengths; // Good aspects

  const SelfiFrameQuality({
    required this.frameId,
    required this.faceScore,
    required this.poseScore,
    required this.lightingScore,
    required this.sharpnessScore,
    required this.finalScore,
    required this.faceCenteredness,
    required this.faceSize,
    required this.headTilt,
    required this.eyeOpenProbability,
    required this.smileProbability,
    required this.shoulderAlignment,
    required this.headPostureQuality,
    required this.brightness,
    required this.noiseLevel,
    required this.blurDetection,
    required this.sharpness,
    required this.issues,
    required this.strengths,
  });

  Map<String, dynamic> toJson() => {
    'frameId': frameId,
    'faceScore': faceScore,
    'poseScore': poseScore,
    'lightingScore': lightingScore,
    'sharpnessScore': sharpnessScore,
    'finalScore': finalScore,
    'faceCenteredness': faceCenteredness,
    'faceSize': faceSize,
    'headTilt': headTilt,
    'eyeOpenProbability': eyeOpenProbability,
    'smileProbability': smileProbability,
    'shoulderAlignment': shoulderAlignment,
    'headPostureQuality': headPostureQuality,
    'brightness': brightness,
    'noiseLevel': noiseLevel,
    'blurDetection': blurDetection,
    'sharpness': sharpness,
    'issues': issues,
    'strengths': strengths,
  };
}

/// Selfie quality analyzer - calculates scores from AI analysis
class SelfieQualityAnalyzer {
  /// Analyze a frame and calculate quality metrics
  static SelfiFrameQuality analyzeFrame(
    AiFrameAnalysis analysis, {
    String frameId = 'frame',
  }) {
    final face = analysis.face;
    final pose = analysis.pose;
    final composition = analysis.composition;

    // Calculate component scores
    final faceScore = _calculateFaceScore(face, analysis);
    final poseScore = _calculatePoseScore(pose, face);
    final lightingScore = _calculateLightingScore(analysis);
    final sharpnessScore = _calculateSharpnessScore(analysis);

    // Extract metrics
    final faceCenteredness = _getFaceCenteredness(composition);
    final faceSize = _getFaceSize(face, analysis);
    final headTilt = _getHeadTilt(face);
    final eyeOpenProb = _getEyeOpenProbability(face);
    final smileProb = _getSmileProbability(face);
    final shoulderAlign = _getShoulderAlignment(pose);
    final headPosture = _getHeadPostureQuality(pose, face);
    final brightness = _getBrightness(analysis);
    final noiseLevel = _getNoiseLevel(analysis);
    final blurDetection = _getBlurDetection(analysis);
    final sharpness = _getSharpness(analysis);

    // Calculate weighted final score
    final finalScore =
        (faceScore * 0.40 +
                poseScore * 0.25 +
                lightingScore * 0.20 +
                sharpnessScore * 0.15)
            .round();

    // Detect issues and strengths
    final issues = _detectIssues(
      face: face,
      pose: pose,
      faceScore: faceScore,
      lightingScore: lightingScore,
      sharpnessScore: sharpnessScore,
      headTilt: headTilt,
      eyeOpenProb: eyeOpenProb,
    );

    final strengths = _detectStrengths(
      finalScore: finalScore,
      faceCenteredness: faceCenteredness,
      smileProb: smileProb,
      shoulderAlign: shoulderAlign,
    );

    return SelfiFrameQuality(
      frameId: frameId,
      faceScore: faceScore,
      poseScore: poseScore,
      lightingScore: lightingScore,
      sharpnessScore: sharpnessScore,
      finalScore: finalScore,
      faceCenteredness: faceCenteredness,
      faceSize: faceSize,
      headTilt: headTilt,
      eyeOpenProbability: eyeOpenProb,
      smileProbability: smileProb,
      shoulderAlignment: shoulderAlign,
      headPostureQuality: headPosture,
      brightness: brightness,
      noiseLevel: noiseLevel,
      blurDetection: blurDetection,
      sharpness: sharpness,
      issues: issues,
      strengths: strengths,
    );
  }

  static int _calculateFaceScore(
    FaceAnalysisResult? face,
    AiFrameAnalysis analysis,
  ) {
    if (face == null || !face.isDetected) return 0;

    var score = 100.0;

    // Centeredness penalty (most important for selfies)
    final centeredness = _getFaceCenteredness(analysis.composition);
    if (centeredness < 0.7) score -= (0.7 - centeredness) * 30;

    // Face size penalty (too small or too large)
    final faceSize = _getFaceSize(face, analysis);
    if (faceSize < 0.15)
      score -= 15;
    else if (faceSize > 0.75)
      score -= 10;

    // Head tilt penalty
    final tilt = _getHeadTilt(face).abs();
    if (tilt > 30)
      score -= 20;
    else if (tilt > 15)
      score -= 10;

    // Eye open penalty
    final eyeOpen = _getEyeOpenProbability(face);
    if (eyeOpen < 0.7) score -= (0.7 - eyeOpen) * 40;

    // Expression penalty (slight preference for smile)
    final smile = _getSmileProbability(face);
    if (smile > 0.6) score += 5;

    return (score.clamp(0, 100)).toInt();
  }

  static int _calculatePoseScore(
    MediaPipePoseResult? pose,
    FaceAnalysisResult? face,
  ) {
    if (pose == null) return 50;

    var score = 100.0;

    // Shoulder alignment penalty
    final shoulderAlign = _getShoulderAlignment(pose);
    if (shoulderAlign < 0.8) score -= (0.8 - shoulderAlign) * 20;

    // Head posture penalty
    final headPosture = _getHeadPostureQuality(pose, face);
    if (headPosture < 0.7) score -= (0.7 - headPosture) * 30;

    return (score.clamp(0, 100)).toInt();
  }

  static int _calculateLightingScore(AiFrameAnalysis analysis) {
    var score = 100.0;

    final brightness = _getBrightness(analysis);
    final noise = _getNoiseLevel(analysis);

    // Brightness penalty
    if (brightness < 0.4)
      score -= 30;
    else if (brightness < 0.5)
      score -= 20;
    else if (brightness > 0.9)
      score -= 15;

    // Noise penalty
    if (noise > 0.3) score -= (noise - 0.3) * 100;

    return (score.clamp(0, 100)).toInt();
  }

  static int _calculateSharpnessScore(AiFrameAnalysis analysis) {
    var score = 100.0;

    final blur = _getBlurDetection(analysis);
    final sharpness = _getSharpness(analysis);

    // Blur penalty
    if (blur > 0.3) score -= (blur - 0.3) * 100;

    // Sharpness bonus
    score += sharpness * 20;

    return (score.clamp(0, 100)).toInt();
  }

  // ===== Metric Extraction Methods =====

  static double _getFaceCenteredness(CompositionAnalysis composition) {
    // Returns 0-1: how centered face is in frame
    if (composition.subjectBoundingBox == null) return 0.5;

    final box = composition.subjectBoundingBox!;
    final frameCenter = 0.5;
    final boxCenterX = box.left + (box.right - box.left) / 2;

    // Perfect center = 1.0, further away = lower
    final distance = (frameCenter - boxCenterX).abs();
    return 1.0 - (distance * 2).clamp(0, 1);
  }

  static double _getFaceSize(
    FaceAnalysisResult? face,
    AiFrameAnalysis analysis,
  ) {
    // Returns 0-1: percentage of frame occupied by face
    if (face == null || face.boundingBox == null) return 0.3;

    final box = face.boundingBox!;
    final faceArea = (box.width ?? 0) * (box.height ?? 0);
    final frameArea = analysis.frameSize.width * analysis.frameSize.height;

    return (faceArea / frameArea).clamp(0, 1);
  }

  static double _getHeadTilt(FaceAnalysisResult? face) {
    // Returns 0-90: degrees of head tilt from vertical
    if (face == null) return 0;
    return (face.headEulerAngleZ ?? 0).abs();
  }

  static double _getEyeOpenProbability(FaceAnalysisResult? face) {
    // Returns 0-1: average eye openness
    if (face == null) return 0;
    final leftOpen = face.leftEyeOpenProbability ?? 0;
    final rightOpen = face.rightEyeOpenProbability ?? 0;
    return (leftOpen + rightOpen) / 2;
  }

  static double _getSmileProbability(FaceAnalysisResult? face) {
    // Returns 0-1: smile detected
    if (face == null) return 0;
    return face.smileProbability ?? 0;
  }

  static double _getShoulderAlignment(MediaPipePoseResult? pose) {
    // Returns 0-1: how level shoulders are
    if (pose == null || pose.landmarks == null) return 0.5;

    // Find left and right shoulder landmarks
    final leftShoulder = pose.landmarks!
        .where((l) => l.name == 'LEFT_SHOULDER')
        .firstOrNull;
    final rightShoulder = pose.landmarks!
        .where((l) => l.name == 'RIGHT_SHOULDER')
        .firstOrNull;

    if (leftShoulder == null || rightShoulder == null) return 0.5;

    final yDiff = (leftShoulder.y - rightShoulder.y).abs();
    return 1.0 - (yDiff / 0.1).clamp(0, 1);
  }

  static double _getHeadPostureQuality(
    MediaPipePoseResult? pose,
    FaceAnalysisResult? face,
  ) {
    // Returns 0-1: quality of head posture
    if (face == null) return 0.5;

    final tilt = _getHeadTilt(face).abs();
    if (tilt > 30) return 0.3;
    if (tilt > 15) return 0.6;
    return 0.9;
  }

  static double _getBrightness(AiFrameAnalysis analysis) {
    // Returns 0-1: brightness level
    return (analysis.lightingQuality / 100).clamp(0, 1);
  }

  static double _getNoiseLevel(AiFrameAnalysis analysis) {
    // Returns 0-1: noise detected (0 = clean, 1 = very noisy)
    // Using composition data if available, otherwise estimate
    return analysis.composition.noise.clamp(0, 1);
  }

  static double _getBlurDetection(AiFrameAnalysis analysis) {
    // Returns 0-1: blur detected (0 = sharp, 1 = very blurry)
    return analysis.composition.blur.clamp(0, 1);
  }

  static double _getSharpness(AiFrameAnalysis analysis) {
    // Returns 0-1: sharpness (inverse of blur)
    return 1.0 - _getBlurDetection(analysis);
  }

  static List<String> _detectIssues({
    required FaceAnalysisResult? face,
    required MediaPipePoseResult? pose,
    required int faceScore,
    required int lightingScore,
    required int sharpnessScore,
    required double headTilt,
    required double eyeOpenProb,
  }) {
    final issues = <String>[];

    if (face == null) {
      issues.add('Face not detected');
      return issues;
    }

    if (faceScore < 50) {
      if (headTilt > 30) {
        issues.add('Straighten your head');
      } else {
        issues.add('Move face to center');
      }
    }

    if (eyeOpenProb < 0.7) {
      issues.add('Open your eyes more');
    }

    if (lightingScore < 60) {
      if (lightingScore < 40) {
        issues.add('Increase lighting significantly');
      } else {
        issues.add('Improve lighting');
      }
    }

    if (sharpnessScore < 60) {
      issues.add('Keep steady - reduce blur');
    }

    return issues;
  }

  static List<String> _detectStrengths({
    required int finalScore,
    required double faceCenteredness,
    required double smileProb,
    required double shoulderAlign,
  }) {
    final strengths = <String>[];

    if (faceCenteredness > 0.8) {
      strengths.add('Perfect face centering');
    }

    if (smileProb > 0.6) {
      strengths.add('Natural smile detected');
    }

    if (shoulderAlign > 0.85) {
      strengths.add('Good posture');
    }

    if (finalScore > 85) {
      strengths.add('Excellent composition');
    }

    return strengths;
  }
}
