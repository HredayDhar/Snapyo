/// Best moment detector - real-time guidance system for perfect selfie timing.

import 'package:snapyo/ai/selfie/quality_metrics.dart';
import 'package:snapyo/ai/selfie/stability_tracker.dart';
import 'package:snapyo/ai/suggestion_engine.dart';

/// Real-time best moment detection
class BestMomentDetector {
  final StabilityTracker stabilityTracker;

  late SelfiFrameQuality _lastQuality;
  late StabilityMetrics _lastStability;

  DateTime? _lastGoodMomentTime;
  int _stabilityFrameCount = 0;

  BestMomentDetector({int stabilityWindowSize = 12})
    : stabilityTracker = StabilityTracker(windowSize: stabilityWindowSize);

  /// Analyze frame and detect if it's a good moment to capture
  BestMomentResult analyzeFrame(AiFrameAnalysis analysis) {
    // Calculate quality for this frame
    _lastQuality = SelfieQualityAnalyzer.analyzeFrame(analysis);

    // Update stability tracking
    _lastStability = stabilityTracker.addFrame(analysis);

    // Calculate moment score (0-100)
    final momentScore = _calculateMomentScore(_lastQuality, _lastStability);

    // Determine guidance message
    final guidance = _getGuidance(momentScore, _lastQuality, _lastStability);

    // Check if this is a good moment to capture
    final isGoodMoment = momentScore > 85 && _lastStability.isStable;

    if (isGoodMoment) {
      _stabilityFrameCount++;
      _lastGoodMomentTime = DateTime.now();
    } else {
      _stabilityFrameCount = 0;
    }

    // Auto-capture if stable good moment for 2+ seconds
    final shouldAutoCapture =
        _stabilityFrameCount > 24; // ~24 frames at 12fps = 2s

    return BestMomentResult(
      momentScore: momentScore,
      qualityMetrics: _lastQuality,
      stabilityMetrics: _lastStability,
      guidance: guidance,
      isGoodMoment: isGoodMoment,
      shouldAutoCapture: shouldAutoCapture,
      stableFrameCount: _stabilityFrameCount,
      confidenceLevel: _getConfidenceLevel(momentScore),
    );
  }

  /// Calculate moment score (0-100)
  int _calculateMomentScore(
    SelfiFrameQuality quality,
    StabilityMetrics stability,
  ) {
    // Weight factors
    const qualityWeight = 0.50;
    const stabilityWeight = 0.30;
    const consistencyWeight = 0.20;

    // Quality component (already 0-100)
    final qualityScore = quality.finalScore;

    // Stability component (0-1 -> 0-100)
    final stabilityScore = (stability.overallStability * 100).toInt();

    // Consistency: are consecutive frames similar quality?
    final recentFrames = stabilityTracker.getLastFrames(5);
    int consistencyScore = 100;
    if (recentFrames.length > 1) {
      // If variance in quality is high, lower consistency
      final qualities = recentFrames
          .map(
            (f) => f.isValid ? 80 : 30,
          ) // Simplified - in real code, track per frame
          .toList();

      double avgQuality = qualities.isEmpty
          ? 50
          : qualities.reduce((a, b) => a + b) / qualities.length;

      double variance = qualities.isEmpty
          ? 0
          : qualities
                    .map((q) => (q - avgQuality) * (q - avgQuality))
                    .reduce((a, b) => a + b) /
                qualities.length;

      consistencyScore = (100 - (variance / 10).clamp(0, 100)).toInt();
    }

    // Calculate weighted score
    final score =
        ((qualityScore * qualityWeight) +
                (stabilityScore * stabilityWeight) +
                (consistencyScore * consistencyWeight))
            .round();

    return score.clamp(0, 100);
  }

  /// Get real-time guidance message
  List<String> _getGuidance(
    int momentScore,
    SelfiFrameQuality quality,
    StabilityMetrics stability,
  ) {
    final guidance = <String>[];

    // Face guidance (highest priority)
    if (quality.faceScore < 50) {
      if (quality.headTilt > 20) {
        guidance.add('Straighten your head');
      } else if (quality.faceCenteredness < 0.7) {
        guidance.add('Center your face');
      } else if (quality.faceSize < 0.2) {
        guidance.add('Move closer');
      }
    }

    // Eyes guidance
    if (quality.eyeOpenProbability < 0.7) {
      guidance.add('Open your eyes');
    }

    // Lighting guidance
    if (quality.lightingScore < 60) {
      if (quality.lightingScore < 40) {
        guidance.add('Need more light');
      } else {
        guidance.add('Improve lighting');
      }
    }

    // Stability guidance
    if (!stability.isStable) {
      if (stability.trend == 'degrading') {
        guidance.add('Hold steady');
      } else if (stability.faceStability < 0.6) {
        guidance.add('Keep face still');
      }
    }

    // Moment score guidance
    if (momentScore > 90) {
      guidance.add('Perfect moment!');
    } else if (momentScore > 75) {
      guidance.add('Looking good...');
    } else if (momentScore > 60) {
      guidance.add('Getting better...');
    }

    // If no guidance needed but still checking
    if (guidance.isEmpty && momentScore < 70) {
      guidance.add('Adjust position');
    }

    return guidance.take(2).toList(); // Max 2 hints
  }

  /// Get confidence level based on moment score
  MomentConfidence _getConfidenceLevel(int score) {
    if (score > 90) return MomentConfidence.excellent;
    if (score > 80) return MomentConfidence.very_good;
    if (score > 70) return MomentConfidence.good;
    if (score > 60) return MomentConfidence.fair;
    return MomentConfidence.poor;
  }

  /// Reset detector
  void reset() {
    stabilityTracker.reset();
    _stabilityFrameCount = 0;
  }

  /// Get summary of current moment state
  MomentSummary getSummary() => MomentSummary(
    lastQuality: _lastQuality,
    lastStability: _lastStability,
    stableFrameCount: _stabilityFrameCount,
    lastGoodMomentTime: _lastGoodMomentTime,
  );
}

/// Best moment analysis result
class BestMomentResult {
  final int momentScore; // 0-100
  final SelfiFrameQuality qualityMetrics;
  final StabilityMetrics stabilityMetrics;
  final List<String> guidance; // Max 2 messages
  final bool isGoodMoment; // >85 score + stable
  final bool shouldAutoCapture; // Ready for auto-capture
  final int stableFrameCount; // Frames in good state
  final MomentConfidence confidenceLevel;

  const BestMomentResult({
    required this.momentScore,
    required this.qualityMetrics,
    required this.stabilityMetrics,
    required this.guidance,
    required this.isGoodMoment,
    required this.shouldAutoCapture,
    required this.stableFrameCount,
    required this.confidenceLevel,
  });

  Map<String, dynamic> toJson() => {
    'momentScore': momentScore,
    'qualityMetrics': qualityMetrics.toJson(),
    'stabilityMetrics': stabilityMetrics.toJson(),
    'guidance': guidance,
    'isGoodMoment': isGoodMoment,
    'shouldAutoCapture': shouldAutoCapture,
    'stableFrameCount': stableFrameCount,
    'confidenceLevel': confidenceLevel.toString(),
  };
}

/// Moment confidence levels
enum MomentConfidence {
  excellent, // >90: Perfect moment!
  very_good, // 80-90: Looking good
  good, // 70-80: Getting better
  fair, // 60-70: Adjust position
  poor, // <60: Try again
}

/// Summary of current moment state
class MomentSummary {
  final SelfiFrameQuality? lastQuality;
  final StabilityMetrics? lastStability;
  final int stableFrameCount;
  final DateTime? lastGoodMomentTime;

  MomentSummary({
    required this.lastQuality,
    required this.lastStability,
    required this.stableFrameCount,
    required this.lastGoodMomentTime,
  });
}

extension on List<StabilityFrame> {
  StabilityFrame? get firstOrNull => isEmpty ? null : first;
}
