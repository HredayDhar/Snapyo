/// Stability tracker - monitors pose and face stability over time for best moment detection.

import 'package:snapyo/ai/suggestion_engine.dart';

/// Tracks stability of pose and face across multiple frames
class StabilityTracker {
  final int windowSize; // Number of frames to track (10-15 typical)
  final List<StabilityFrame> _frames = [];

  /// Creates stability tracker with optional window size
  StabilityTracker({this.windowSize = 12});

  /// Add a new frame and calculate stability
  StabilityMetrics addFrame(AiFrameAnalysis analysis) {
    final frame = StabilityFrame(
      timestamp: DateTime.now(),
      faceX: _extractFaceX(analysis),
      faceY: _extractFaceY(analysis),
      headRotationZ: _extractHeadRotation(analysis),
      headRotationX: _extractHeadRotationX(analysis),
      shoulderX: _extractShoulderX(analysis),
      brightness: analysis.lightingQuality,
      isValid: analysis.face?.isDetected ?? false,
    );

    _frames.add(frame);

    // Keep only recent frames
    if (_frames.length > windowSize) {
      _frames.removeAt(0);
    }

    return calculateMetrics();
  }

  /// Calculate stability metrics for current window
  StabilityMetrics calculateMetrics() {
    if (_frames.isEmpty) {
      return StabilityMetrics.empty();
    }

    final validFrames = _frames.where((f) => f.isValid).toList();

    if (validFrames.isEmpty) {
      return StabilityMetrics.empty();
    }

    // Calculate stability for each metric
    final faceStability = _calculateStability(
      validFrames.map((f) => f.faceX).toList(),
      validFrames.map((f) => f.faceY).toList(),
    );

    final headRotationStability = _calculateRotationStability(
      validFrames.map((f) => f.headRotationZ).toList(),
    );

    final shoulderStability = _calculateStability(
      validFrames.map((f) => f.shoulderX).toList(),
      [],
    );

    final brightnessStability = _calculateBrightnessStability(
      validFrames.map((f) => f.brightness).toList(),
    );

    // Weighted average for overall stability
    final overallStability =
        (faceStability * 0.40 +
        headRotationStability * 0.30 +
        shoulderStability * 0.15 +
        brightnessStability * 0.15);

    return StabilityMetrics(
      timestamp: DateTime.now(),
      faceStability: faceStability,
      headRotationStability: headRotationStability,
      shoulderStability: shoulderStability,
      brightnessStability: brightnessStability,
      overallStability: overallStability,
      frameCount: validFrames.length,
      isStable: overallStability > 0.75,
      trend: _calculateTrend(),
    );
  }

  /// Calculate stability from XY coordinates
  double _calculateStability(List<double> xValues, List<double> yValues) {
    if (xValues.isEmpty) return 0;

    double xStdDev = _calculateStdDev(xValues);
    double yStdDev = yValues.isEmpty ? 0 : _calculateStdDev(yValues);

    // Convert std dev to stability score (0-1)
    // Higher std dev = less stable
    const maxDeviation = 50.0; // Maximum acceptable std deviation
    final avgDev = (xStdDev + yStdDev) / 2;

    return 1.0 - (avgDev / maxDeviation).clamp(0, 1);
  }

  /// Calculate stability for rotation (0-360 circular)
  double _calculateRotationStability(List<double> rotationValues) {
    if (rotationValues.isEmpty) return 0;

    // Convert rotations to sin/cos for proper circular averaging
    double sumSin = 0, sumCos = 0;
    for (final rot in rotationValues) {
      sumSin += (rot * 3.14159 / 180).sin();
      sumCos += (rot * 3.14159 / 180).cos();
    }

    final meanAngle = (sumSin / rotationValues.length).atan2(
      sumCos / rotationValues.length,
    );

    // Calculate variance from mean
    double sumSquaredDiff = 0;
    for (final rot in rotationValues) {
      final rad = rot * 3.14159 / 180;
      final diff = _circularDistance(rad, meanAngle);
      sumSquaredDiff += diff * diff;
    }

    final variance = sumSquaredDiff / rotationValues.length;
    const maxVariance = 0.5; // Radians

    return 1.0 - (variance / maxVariance).clamp(0, 1);
  }

  /// Calculate brightness stability
  double _calculateBrightnessStability(List<int> brightnessValues) {
    if (brightnessValues.isEmpty) return 0;

    final stdDev = _calculateStdDev(
      brightnessValues.map((v) => v.toDouble()).toList(),
    );

    const maxStdDev = 20.0; // Maximum acceptable brightness change
    return 1.0 - (stdDev / maxStdDev).clamp(0, 1);
  }

  /// Calculate standard deviation
  double _calculateStdDev(List<double> values) {
    if (values.isEmpty) return 0;

    final mean = values.reduce((a, b) => a + b) / values.length;
    final variance =
        values.map((v) => (v - mean) * (v - mean)).reduce((a, b) => a + b) /
        values.length;

    return variance.sqrt();
  }

  /// Calculate circular distance between two angles (in radians)
  double _circularDistance(double angle1, double angle2) {
    double diff = (angle1 - angle2).abs();
    if (diff > 3.14159) {
      diff = 6.28318 - diff;
    }
    return diff;
  }

  /// Calculate trend (is it improving or getting worse?)
  String _calculateTrend() {
    if (_frames.length < 3) return 'steady';

    final recentFrames = _frames.sublist(
      (_frames.length - 3).clamp(0, _frames.length),
    );

    final stabilityScores = recentFrames.map((f) {
      final xs = [f.faceX];
      final ys = [f.faceY];
      return _calculateStability(xs, ys);
    }).toList();

    if (stabilityScores.length < 2) return 'steady';

    double trend = 0;
    for (int i = 1; i < stabilityScores.length; i++) {
      trend += stabilityScores[i] - stabilityScores[i - 1];
    }

    if (trend > 0.05) return 'improving';
    if (trend < -0.05) return 'degrading';
    return 'steady';
  }

  /// Extract face X position (normalized 0-1)
  double _extractFaceX(AiFrameAnalysis analysis) {
    if (analysis.face?.boundingBox == null) return 0.5;
    final box = analysis.face!.boundingBox!;
    return box.left + (box.right - box.left) / 2;
  }

  /// Extract face Y position (normalized 0-1)
  double _extractFaceY(AiFrameAnalysis analysis) {
    if (analysis.face?.boundingBox == null) return 0.5;
    final box = analysis.face!.boundingBox!;
    return box.top + (box.bottom - box.top) / 2;
  }

  /// Extract head rotation Z (yaw)
  double _extractHeadRotation(AiFrameAnalysis analysis) {
    return analysis.face?.headEulerAngleZ ?? 0;
  }

  /// Extract head rotation X (pitch)
  double _extractHeadRotationX(AiFrameAnalysis analysis) {
    return analysis.face?.headEulerAngleX ?? 0;
  }

  /// Extract shoulder X position
  double _extractShoulderX(AiFrameAnalysis analysis) {
    if (analysis.pose?.landmarks == null) return 0.5;

    final leftShoulder = analysis.pose!.landmarks!
        .where((l) => l.name == 'LEFT_SHOULDER')
        .firstOrNull;

    if (leftShoulder == null) return 0.5;
    return leftShoulder.x.clamp(0, 1);
  }

  /// Reset all tracking
  void reset() {
    _frames.clear();
  }

  /// Get last N frames
  List<StabilityFrame> getLastFrames(int count) {
    final start = (_frames.length - count).clamp(0, _frames.length);
    return _frames.sublist(start);
  }
}

/// Single frame stability data
class StabilityFrame {
  final DateTime timestamp;
  final double faceX; // 0-1
  final double faceY; // 0-1
  final double headRotationZ; // degrees
  final double headRotationX; // degrees
  final double shoulderX; // 0-1
  final int brightness; // 0-100
  final bool isValid;

  StabilityFrame({
    required this.timestamp,
    required this.faceX,
    required this.faceY,
    required this.headRotationZ,
    required this.headRotationX,
    required this.shoulderX,
    required this.brightness,
    required this.isValid,
  });
}

/// Stability metrics for a frame window
class StabilityMetrics {
  final DateTime timestamp;
  final double faceStability; // 0-1
  final double headRotationStability; // 0-1
  final double shoulderStability; // 0-1
  final double brightnessStability; // 0-1
  final double overallStability; // 0-1: weighted average
  final int frameCount;
  final bool isStable; // >0.75 = stable
  final String trend; // 'improving', 'steady', 'degrading'

  const StabilityMetrics({
    required this.timestamp,
    required this.faceStability,
    required this.headRotationStability,
    required this.shoulderStability,
    required this.brightnessStability,
    required this.overallStability,
    required this.frameCount,
    required this.isStable,
    required this.trend,
  });

  factory StabilityMetrics.empty() => StabilityMetrics(
    timestamp: DateTime.now(),
    faceStability: 0,
    headRotationStability: 0,
    shoulderStability: 0,
    brightnessStability: 0,
    overallStability: 0,
    frameCount: 0,
    isStable: false,
    trend: 'steady',
  );

  Map<String, dynamic> toJson() => {
    'timestamp': timestamp.toIso8601String(),
    'faceStability': faceStability.toStringAsFixed(2),
    'headRotationStability': headRotationStability.toStringAsFixed(2),
    'shoulderStability': shoulderStability.toStringAsFixed(2),
    'brightnessStability': brightnessStability.toStringAsFixed(2),
    'overallStability': overallStability.toStringAsFixed(2),
    'frameCount': frameCount,
    'isStable': isStable,
    'trend': trend,
  };
}
