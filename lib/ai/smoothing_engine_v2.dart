/// Production-grade temporal smoothing engine with frame interpolation.
/// Eliminates flicker and provides smooth, stable AI output.

import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// High-precision smoothing engine with multi-layer filtering.
class ProductionSmoothingEngine {
  final int maxFrames;
  final double decayFactor; // How fast old frames decay (0.7-0.95)

  final ListQueue<_FrameData> _scoreHistory = ListQueue();
  final ListQueue<String> _issueKeyHistory = ListQueue();

  String? _stableIssueKey;
  int _frameSinceIssueChanged = 0;
  double _lastSmoothedScore = 0;

  ProductionSmoothingEngine({this.maxFrames = 10, this.decayFactor = 0.85});

  /// Input: raw frame score
  /// Output: smoothed score + suggestion stability info
  SmoothedScoreResult smoothScore({
    required double rawScore,
    required String issueKey,
    required bool poseStable,
  }) {
    // Add weighted score sample
    _scoreHistory.addLast(
      _FrameData(score: rawScore, weight: 1.0, timestamp: DateTime.now()),
    );

    // Apply decay to old frames
    _applyDecay();

    // Trim history
    while (_scoreHistory.length > maxFrames) {
      _scoreHistory.removeFirst();
    }

    // Calculate weighted average (newest frames weighted higher)
    final smoothedScore = _calculateWeightedAverage();
    final scoreDelta = smoothedScore - _lastSmoothedScore;

    // Track issue stability
    _issueKeyHistory.addLast(issueKey);
    while (_issueKeyHistory.length > maxFrames) {
      _issueKeyHistory.removeFirst();
    }
    _updateStableIssueKey();

    _lastSmoothedScore = smoothedScore;

    return SmoothedScoreResult(
      smoothedScore: smoothedScore.clamp(0, 100),
      scoreDelta: scoreDelta,
      isStable: _frameSinceIssueChanged >= 3,
      stableIssueKey: _stableIssueKey,
    );
  }

  /// Apply exponential decay to older frames
  void _applyDecay() {
    final list = _scoreHistory.toList();
    for (int i = 0; i < list.length; i++) {
      final decayAmount = math.pow(decayFactor, list.length - i - 1).toDouble();
      list[i].weight *= decayAmount;
    }
  }

  /// Weighted moving average with exponential bias toward recent frames
  double _calculateWeightedAverage() {
    if (_scoreHistory.isEmpty) return _lastSmoothedScore;

    double weightedSum = 0;
    double weightSum = 0;

    final list = _scoreHistory.toList();
    for (int i = 0; i < list.length; i++) {
      final item = list[i];
      // Exponential weight: newer = higher
      final exponentialWeight = math.pow(1.5, i).toDouble();
      final combinedWeight = item.weight * exponentialWeight;

      weightedSum += item.score * combinedWeight;
      weightSum += combinedWeight;
    }

    return weightSum > 0 ? weightedSum / weightSum : _lastSmoothedScore;
  }

  /// Require same issue for 3 consecutive frames to be "stable"
  void _updateStableIssueKey() {
    final recent = _issueKeyHistory.toList();

    if (recent.isEmpty) return;

    // Check last 3 frames for same issue
    if (recent.length >= 3) {
      final tail = recent.sublist(math.max(0, recent.length - 3));
      if (tail.every((k) => k == tail.first) && tail.first.isNotEmpty) {
        if (tail.first != _stableIssueKey) {
          _stableIssueKey = tail.first;
          _frameSinceIssueChanged = 0;
        } else {
          _frameSinceIssueChanged++;
        }
        return;
      }
    }

    _frameSinceIssueChanged++;
    if (_frameSinceIssueChanged > 5) {
      _stableIssueKey = null;
      _frameSinceIssueChanged = 0;
    }
  }

  void reset() {
    _scoreHistory.clear();
    _issueKeyHistory.clear();
    _stableIssueKey = null;
    _frameSinceIssueChanged = 0;
    _lastSmoothedScore = 0;
  }
}

class _FrameData {
  final double score;
  double weight;
  final DateTime timestamp;

  _FrameData({
    required this.score,
    required this.weight,
    required this.timestamp,
  });
}

class SmoothedScoreResult {
  final double smoothedScore; // 0-100
  final double scoreDelta;
  final bool isStable;
  final String? stableIssueKey;

  SmoothedScoreResult({
    required this.smoothedScore,
    required this.scoreDelta,
    required this.isStable,
    required this.stableIssueKey,
  });

  int get displayScore => smoothedScore.round().clamp(0, 100);
}

/// Animated interpolation for smooth UI transitions
class ScoreAnimationInterpolator {
  double _currentDisplayScore = 0;
  double _targetScore = 0;
  static const double _smoothFactor = 0.15; // 0.1-0.3 for smooth feel

  double interpolateTowardTarget({
    required double targetScore,
    double smoothFactor = _smoothFactor,
  }) {
    _targetScore = targetScore.clamp(0, 100);
    _currentDisplayScore +=
        (_targetScore - _currentDisplayScore) * smoothFactor;
    return _currentDisplayScore.clamp(0, 100);
  }

  void jumpToTarget(double score) {
    _currentDisplayScore = score.clamp(0, 100);
    _targetScore = score.clamp(0, 100);
  }

  double get currentDisplayScore => _currentDisplayScore;
  double get targetScore => _targetScore;
}

/// Suggestion stabilization with cooldown
class SuggestionStabilizer {
  final Duration stabilizationDuration;

  String? _lastSuggestion;
  DateTime? _lastSuggestionTime;

  SuggestionStabilizer({
    this.stabilizationDuration = const Duration(milliseconds: 300),
  });

  /// Returns stabilized suggestion or null if too soon to change
  String? stabilize({required String? newSuggestion}) {
    final now = DateTime.now();

    // First suggestion
    if (_lastSuggestion == null) {
      _lastSuggestion = newSuggestion;
      _lastSuggestionTime = now;
      return newSuggestion;
    }

    // Same suggestion - keep it
    if (newSuggestion == _lastSuggestion) {
      return newSuggestion;
    }

    // Different suggestion - check cooldown
    if (_lastSuggestionTime != null &&
        now.difference(_lastSuggestionTime!) >= stabilizationDuration) {
      _lastSuggestion = newSuggestion;
      _lastSuggestionTime = now;
      return newSuggestion;
    }

    // Too soon to change - keep old suggestion
    return _lastSuggestion;
  }

  void reset() {
    _lastSuggestion = null;
    _lastSuggestionTime = null;
  }
}
