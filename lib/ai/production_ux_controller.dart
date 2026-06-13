/// Production-grade iPhone-style camera UX controller.
/// Smooth animations, minimal UI, professional feel.

import 'dart:async';
import 'package:flutter/foundation.dart';

/// Represents the complete UX state for rendering
class ProductionCameraUxState extends ChangeNotifier {
  // Score display
  double _displayScore = 0;
  double _targetScore = 0;
  double _scoreDelta = 0;
  
  // Suggestion display
  String? _primarySuggestion;
  String? _targetPrimarySuggestion;
  List<String> _secondarySuggestions = [];
  
  // Status indicators
  bool _bestShotFound = false;
  bool _poseStable = false;
  
  // Animation states
  double _suggestionOpacity = 0;
  double _scoreRingOpacity = 1;
  bool _isAnimatingScore = false;
  
  // Performance metrics
  int _fps = 60;
  DateTime _lastFrameTime = DateTime.now();

  // Getters - all UI should read from these
  double get displayScore => _displayScore;
  double get scoreDelta => _scoreDelta;
  String? get primarySuggestion => _primarySuggestion;
  List<String> get secondarySuggestions => _secondarySuggestions;
  bool get bestShotFound => _bestShotFound;
  bool get poseStable => _poseStable;
  double get suggestionOpacity => _suggestionOpacity;
  double get scoreRingOpacity => _scoreRingOpacity;
  int get fps => _fps;

  /// Update score with smooth animation
  void updateScore({
    required double smoothedScore,
    required double scoreDelta,
  }) {
    _targetScore = smoothedScore.clamp(0, 100);
    _scoreDelta = scoreDelta;
    
    // Start animation if score changed significantly
    if ((_targetScore - _displayScore).abs() > 1) {
      _isAnimatingScore = true;
      _animateScore();
    }

    // Calculate FPS
    final now = DateTime.now();
    final frameDelta = now.difference(_lastFrameTime).inMilliseconds;
    if (frameDelta > 0) {
      _fps = (1000 / frameDelta).round();
    }
    _lastFrameTime = now;

    notifyListeners();
  }

  /// Update suggestion with fade animation
  Future<void> updateSuggestion({
    required String? newSuggestion,
    required List<String> newSecondary,
  }) async {
    // If suggestion changed, fade out old and fade in new
    if (newSuggestion != _targetPrimarySuggestion) {
      // Fade out
      _suggestionOpacity = 0;
      notifyListeners();
      await Future.delayed(const Duration(milliseconds: 100));

      // Update suggestion
      _targetPrimarySuggestion = newSuggestion;
      _primarySuggestion = newSuggestion;
      _secondarySuggestions = newSecondary;

      // Fade in
      _suggestionOpacity = 1;
      notifyListeners();
    }
  }

  /// Update best shot indicator
  void updateBestShotStatus({required bool bestShotFound}) {
    if (bestShotFound != _bestShotFound) {
      _bestShotFound = bestShotFound;
      if (bestShotFound) {
        _animateBestShotFound();
      }
      notifyListeners();
    }
  }

  /// Update pose stability
  void updatePoseStability({required bool isStable}) {
    if (isStable != _poseStable) {
      _poseStable = isStable;
      notifyListeners();
    }
  }

  /// Smooth score animation (internal)
  void _animateScore() {
    if ((_displayScore - _targetScore).abs() < 0.5) {
      _displayScore = _targetScore;
      _isAnimatingScore = false;
      return;
    }

    // Linear interpolation toward target (smooth but not too slow)
    final delta = (_targetScore - _displayScore) * 0.2;
    _displayScore += delta;
    
    notifyListeners();
  }

  /// Pulse animation when best shot is found (internal)
  void _animateBestShotFound() async {
    // Pulse the score ring to indicate best shot
    for (int i = 0; i < 3; i++) {
      _scoreRingOpacity = 0.7;
      notifyListeners();
      await Future.delayed(const Duration(milliseconds: 150));
      
      _scoreRingOpacity = 1;
      notifyListeners();
      await Future.delayed(const Duration(milliseconds: 150));
    }
  }

  void reset() {
    _displayScore = 0;
    _targetScore = 0;
    _primarySuggestion = null;
    _targetPrimarySuggestion = null;
    _secondarySuggestions = [];
    _bestShotFound = false;
    _poseStable = false;
    _suggestionOpacity = 0;
    _scoreRingOpacity = 1;
    notifyListeners();
  }
}

/// Orchestrates smooth UX updates from raw AI data
class ProductionUxOrchestrator {
  final ProductionCameraUxState state;
  final Duration scoreAnimationDuration;
  final Duration suggestionFadeDuration;

  ProductionUxOrchestrator({
    ProductionCameraUxState? state,
    this.scoreAnimationDuration = const Duration(milliseconds: 300),
    this.suggestionFadeDuration = const Duration(milliseconds: 200),
  }) : state = state ?? ProductionCameraUxState();

  /// Process raw AI frame analysis and update UX smoothly
  void processFrameAnalysis({
    required double smoothedScore,
    required double scoreDelta,
    required String? suggestion,
    required List<String> secondarySuggestions,
    required bool bestShotFound,
    required bool poseStable,
  }) {
    // Update score (always smooth)
    state.updateScore(
      smoothedScore: smoothedScore,
      scoreDelta: scoreDelta,
    );

    // Update suggestion (with fade animation)
    state.updateSuggestion(
      newSuggestion: suggestion,
      newSecondary: secondarySuggestions,
    );

    // Update status indicators
    state.updateBestShotStatus(bestShotFound: bestShotFound);
    state.updatePoseStability(isStable: poseStable);
  }

  /// Force immediate update (for initialization or debug)
  void jumpToState({
    required double score,
    required String? suggestion,
    required List<String> secondary,
    required bool bestShotFound,
    required bool poseStable,
  }) {
    state._displayScore = score;
    state._targetScore = score;
    state._primarySuggestion = suggestion;
    state._targetPrimarySuggestion = suggestion;
    state._secondarySuggestions = secondary;
    state._bestShotFound = bestShotFound;
    state._poseStable = poseStable;
    state._suggestionOpacity = suggestion != null ? 1 : 0;
    state.notifyListeners();
  }

  void reset() => state.reset();
}

/// iPhone-style score ring painter helper
class ScoreRingPainterHelper {
  static const double strokeWidth = 4.0;
  static const double radius = 40.0;

  /// Get color based on score (red -> orange -> green gradient)
  static Color getScoreColor(int score) {
    if (score < 33) {
      // Red to Orange
      final ratio = score / 33;
      return Color.lerp(
        const Color(0xFFFF3B30),
        const Color(0xFFFF9500),
        ratio,
      )!;
    } else if (score < 66) {
      // Orange to Yellow
      final ratio = (score - 33) / 33;
      return Color.lerp(
        const Color(0xFFFF9500),
        const Color(0xFFFFD60A),
        ratio,
      )!;
    } else {
      // Yellow to Green
      final ratio = (score - 66) / 34;
      return Color.lerp(
        const Color(0xFFFFD60A),
        const Color(0xFF34C759),
        ratio,
      )!;
    }
  }

  /// Get arc sweep angle for score (0-360 degrees)
  static double getArcSweep(int score) {
    return (score / 100.0) * 360.0;
  }

  /// Animate arc sweep smoothly
  static double animateArcSweep({
    required double currentSweep,
    required double targetSweep,
  }) {
    final delta = (targetSweep - currentSweep) * 0.15;
    return currentSweep + delta;
  }
}

/// Suggestion bubble animation helper
class SuggestionBubbleHelper {
  static const double maxWidth = 280.0;
  static const double horizontalPadding = 16.0;
  static const double verticalPadding = 12.0;
  static const double borderRadius = 24.0;

  /// Get ideal position for suggestion bubble (iPhone-style bottom)
  static Offset getSuggestionPosition(double screenHeight) {
    return Offset(0, screenHeight - 120);
  }

  /// Get text style for suggestion (clean, minimal)
  static TextStyle getSuggestionTextStyle() {
    return const TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w500,
      color: Colors.white,
      letterSpacing: 0.5,
    );
  }

  /// Determine if suggestion should show secondary hints
  static bool shouldShowSecondary(List<String> secondary, int maxSecondary) {
    return secondary.isNotEmpty && secondary.length <= maxSecondary;
  }
}

/// Focus guide helper for framing assistance
class FocusGuideHelper {
  static const double centerDotRadius = 2.0;
  static const double guideFrameSize = 120.0;
  static const double guideStrokeWidth = 1.5;
  static const int guideCornerSize = 20;

  static void drawCenterDot(Canvas canvas, Size size, Color color) {
    final center = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(
      center,
      centerDotRadius,
      Paint()..color = color.withValues(alpha: 0.6),
    );
  }

  static void drawCornerGuides(Canvas canvas, Size size, Color color) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.4)
      ..strokeWidth = guideStrokeWidth
      ..style = PaintingStyle.stroke;

    final corners = [
      // Top-left
      Rect.fromLTWH(
        guideFrameSize / 2,
        guideFrameSize / 2,
        guideCornerSize * 2,
        guideCornerSize * 2,
      ),
      // Top-right
      Rect.fromLTWH(
        size.width - guideFrameSize / 2 - guideCornerSize * 2,
        guideFrameSize / 2,
        guideCornerSize * 2,
        guideCornerSize * 2,
      ),
      // Bottom-left
      Rect.fromLTWH(
        guideFrameSize / 2,
        size.height - guideFrameSize / 2 - guideCornerSize * 2,
        guideCornerSize * 2,
        guideCornerSize * 2,
      ),
      // Bottom-right
      Rect.fromLTWH(
        size.width - guideFrameSize / 2 - guideCornerSize * 2,
        size.height - guideFrameSize / 2 - guideCornerSize * 2,
        guideCornerSize * 2,
        guideCornerSize * 2,
      ),
    ];

    for (final corner in corners) {
      // Draw corner brackets
      canvas.drawLine(corner.topLeft, corner.topLeft + Offset(guideCornerSize, 0), paint);
      canvas.drawLine(corner.topLeft, corner.topLeft + Offset(0, guideCornerSize), paint);
    }
  }
}

import 'package:flutter/material.dart';
