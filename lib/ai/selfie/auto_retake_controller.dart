/// Auto-retake controller - automatically triggers retake if selfies are bad.

import 'package:snapyo/ai/selfie/best_selfie_analyzer.dart';

/// Auto-retake decision result
class AutoRetakeDecision {
  final bool shouldRetake; // Should user retake photos?
  final String reason; // Why retake is recommended
  final List<String> suggestions; // How to improve
  final double qualityScore; // Best photo quality
  final RetakeReason retakeReason;

  AutoRetakeDecision({
    required this.shouldRetake,
    required this.reason,
    required this.suggestions,
    required this.qualityScore,
    required this.retakeReason,
  });

  factory AutoRetakeDecision.accept() => AutoRetakeDecision(
    shouldRetake: false,
    reason: 'Photos are good quality',
    suggestions: [],
    qualityScore: 100,
    retakeReason: RetakeReason.none,
  );

  Map<String, dynamic> toJson() => {
    'shouldRetake': shouldRetake,
    'reason': reason,
    'suggestions': suggestions,
    'qualityScore': qualityScore.toStringAsFixed(1),
    'retakeReason': retakeReason.toString(),
  };
}

/// Reasons for retaking photos
enum RetakeReason {
  none,
  lowQuality, // Best score too low
  noFaceDetected, // Face detection failed
  poorLighting, // Dark images
  motionBlur, // Images too blurry
  inconsistentQuality, // Large variation in quality
  eyesClosed, // Eyes not open
  extremeHeadTilt, // Head tilted too much
}

/// Auto-retake controller
class AutoRetakeController {
  final int maxRetries;
  final int minimumQualityThreshold;
  final Duration retryDelay;

  int _retryCount = 0;
  DateTime? _lastRetryTime;

  AutoRetakeController({
    this.maxRetries = 3,
    this.minimumQualityThreshold = 60,
    this.retryDelay = const Duration(seconds: 2),
  });

  /// Check if burst should be retaken
  AutoRetakeDecision shouldRetake(BestSelfieAnalysisResult analysis) {
    _retryCount++;

    // Max retries reached
    if (_retryCount >= maxRetries) {
      return AutoRetakeDecision(
        shouldRetake: false,
        reason: 'Maximum retries reached. Using best available photo.',
        suggestions: [],
        qualityScore: analysis.bestSelfie.score.toDouble(),
        retakeReason: RetakeReason.none,
      );
    }

    // Check quality threshold
    if (analysis.bestSelfie.score < minimumQualityThreshold) {
      return AutoRetakeDecision(
        shouldRetake: true,
        reason: 'Photos are too low quality (${analysis.bestSelfie.score}/100)',
        suggestions: _getSuggestionsForQuality(analysis),
        qualityScore: analysis.bestSelfie.score.toDouble(),
        retakeReason: RetakeReason.lowQuality,
      );
    }

    // Check for face detection issues
    if (analysis.stats.validFrames == 0) {
      return AutoRetakeDecision(
        shouldRetake: true,
        reason: 'No faces detected in photos. Try again.',
        suggestions: [
          'Ensure your face is visible',
          'Face camera directly',
          'Check lighting',
        ],
        qualityScore: analysis.bestSelfie.score.toDouble(),
        retakeReason: RetakeReason.noFaceDetected,
      );
    }

    // Check for most common issues
    final topIssue = analysis.stats.topIssue;
    if (topIssue.contains('eyes') || topIssue.contains('open')) {
      return AutoRetakeDecision(
        shouldRetake: true,
        reason: 'Eyes are closed or not clearly visible in most photos',
        suggestions: [
          'Open your eyes wider',
          'Look directly at camera',
          'Try again',
        ],
        qualityScore: analysis.bestSelfie.score.toDouble(),
        retakeReason: RetakeReason.eyesClosed,
      );
    }

    if (topIssue.contains('tilt') || topIssue.contains('head')) {
      return AutoRetakeDecision(
        shouldRetake: true,
        reason: 'Head is tilted too much in most photos',
        suggestions: ['Keep your head straight', 'Look forward', 'Try again'],
        qualityScore: analysis.bestSelfie.score.toDouble(),
        retakeReason: RetakeReason.extremeHeadTilt,
      );
    }

    if (topIssue.contains('light') || topIssue.contains('bright')) {
      return AutoRetakeDecision(
        shouldRetake: true,
        reason: 'Lighting is too dark in most photos',
        suggestions: ['Move to brighter area', 'Face the light', 'Try again'],
        qualityScore: analysis.bestSelfie.score.toDouble(),
        retakeReason: RetakeReason.poorLighting,
      );
    }

    if (topIssue.contains('blur') || topIssue.contains('steady')) {
      return AutoRetakeDecision(
        shouldRetake: true,
        reason: 'Photos are too blurry. Hold camera steady.',
        suggestions: ['Keep camera still', 'Avoid movement', 'Try again'],
        qualityScore: analysis.bestSelfie.score.toDouble(),
        retakeReason: RetakeReason.motionBlur,
      );
    }

    // Check for inconsistent quality (too much variation)
    if (_hasInconsistentQuality(analysis)) {
      return AutoRetakeDecision(
        shouldRetake: true,
        reason: 'Quality varies too much between photos',
        suggestions: [
          'Keep position stable',
          'Avoid moving between shots',
          'Try again',
        ],
        qualityScore: analysis.bestSelfie.score.toDouble(),
        retakeReason: RetakeReason.inconsistentQuality,
      );
    }

    // All checks passed
    _lastRetryTime = DateTime.now();
    return AutoRetakeDecision(
      shouldRetake: false,
      reason: 'Photos meet quality standards!',
      suggestions: [],
      qualityScore: analysis.bestSelfie.score.toDouble(),
      retakeReason: RetakeReason.none,
    );
  }

  /// Get specific suggestions for quality issues
  static List<String> _getSuggestionsForQuality(
    BestSelfieAnalysisResult analysis,
  ) {
    final suggestions = <String>[];

    final quality = analysis.bestSelfie.quality;

    if (quality.faceScore < 50) {
      suggestions.add('Center your face in the frame');
    }

    if (quality.lightingScore < 50) {
      suggestions.add('Move to a brighter location');
    }

    if (quality.sharpnessScore < 50) {
      suggestions.add('Keep the camera steady');
    }

    if (quality.poseScore < 50) {
      suggestions.add('Improve your posture');
    }

    suggestions.addAll(quality.issues);

    return suggestions.take(3).toList();
  }

  /// Check if quality is too inconsistent
  static bool _hasInconsistentQuality(BestSelfieAnalysisResult analysis) {
    if (analysis.rankedSelfies.length < 3) return false;

    final scores = analysis.rankedSelfies.map((s) => s.score).toList();

    // Calculate standard deviation
    final mean = scores.reduce((a, b) => a + b) / scores.length;
    final variance =
        scores.map((s) => (s - mean) * (s - mean)).reduce((a, b) => a + b) /
        scores.length;

    final stdDev = variance.sqrt();

    // If std dev > 20 points, quality is too inconsistent
    return stdDev > 20;
  }

  /// Can attempt another retry?
  bool canRetry() {
    if (_retryCount >= maxRetries) return false;

    // Check delay between retries
    if (_lastRetryTime != null) {
      final timeSinceLastRetry = DateTime.now().difference(_lastRetryTime!);
      return timeSinceLastRetry >= retryDelay;
    }

    return true;
  }

  /// Get retry count
  int getRetryCount() => _retryCount;

  /// Get remaining retries
  int getRemainingRetries() => (maxRetries - _retryCount).clamp(0, maxRetries);

  /// Reset retry counter
  void reset() {
    _retryCount = 0;
    _lastRetryTime = null;
  }

  /// Get retry status string
  String getRetryStatusString() {
    return 'Attempt ${_retryCount + 1}/$maxRetries';
  }

  /// Get detailed retake metrics
  RetakeMetrics getRetakeMetrics(BestSelfieAnalysisResult analysis) {
    return RetakeMetrics(
      retryCount: _retryCount,
      maxRetries: maxRetries,
      qualityScore: analysis.bestSelfie.score,
      qualityThreshold: minimumQualityThreshold,
      bestQualityFound: analysis.stats.maxScore,
      worstQualityFound: analysis.stats.minScore,
      framesAboveThreshold: analysis.stats.framesAbove75,
      averageQuality: analysis.stats.averageScore.toInt(),
    );
  }
}

/// Metrics for retake tracking
class RetakeMetrics {
  final int retryCount;
  final int maxRetries;
  final int qualityScore;
  final int qualityThreshold;
  final int bestQualityFound;
  final int worstQualityFound;
  final int framesAboveThreshold;
  final int averageQuality;

  RetakeMetrics({
    required this.retryCount,
    required this.maxRetries,
    required this.qualityScore,
    required this.qualityThreshold,
    required this.bestQualityFound,
    required this.worstQualityFound,
    required this.framesAboveThreshold,
    required this.averageQuality,
  });

  Map<String, dynamic> toJson() => {
    'retryCount': retryCount,
    'maxRetries': maxRetries,
    'qualityScore': qualityScore,
    'qualityThreshold': qualityThreshold,
    'bestQualityFound': bestQualityFound,
    'worstQualityFound': worstQualityFound,
    'framesAboveThreshold': framesAboveThreshold,
    'averageQuality': averageQuality,
  };
}
